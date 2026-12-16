#!/usr/bin/env bash
set -euo pipefail

case "${ANDROID_SUITE:-}" in
  foundation)
    tests=(
      integration_test/foundation_migration_test.dart
      integration_test/foundation_offline_test.dart
      integration_test/foundation_platform_test.dart
      integration_test/foundation_staging_supabase_test.dart
      integration_test/foundation_supabase_test.dart
      integration_test/foundation_sync_test.dart
    )
    ;;
  tasks)
    tests=(
      integration_test/tasks_checklist_history_test.dart
      integration_test/tasks_completion_sync_test.dart
      integration_test/tasks_localized_route_test.dart
      integration_test/tasks_offline_sync_test.dart
      integration_test/focus_flow_test.dart
      integration_test/focus_offline_sync_test.dart
      integration_test/focus_localized_route_test.dart
      integration_test/projects_flow_test.dart
      integration_test/projects_map_pair_test.dart
      integration_test/projects_offline_sync_test.dart
      integration_test/overview_flow_test.dart
    )
    ;;
  habits)
    tests=(
      integration_test/habits_edit_delete_test.dart
      integration_test/habits_localized_route_test.dart
      integration_test/habits_offline_sync_test.dart
      integration_test/habits_streak_history_test.dart
    )
    ;;
  habits-today)
    tests=(
      integration_test/habits_edit_delete_test.dart
      integration_test/habits_localized_route_test.dart
      integration_test/habits_offline_sync_test.dart
      integration_test/habits_streak_history_test.dart
      integration_test/today_dashboard_test.dart
      integration_test/today_performance_test.dart
      integration_test/today_sync_test.dart
    )
    ;;
  mind-maps)
    tests=(
      integration_test/mind_maps_editor_test.dart
      integration_test/mind_maps_library_test.dart
      integration_test/mind_maps_localized_route_test.dart
      integration_test/mind_maps_offline_sync_test.dart
      integration_test/mind_maps_staging_sync_test.dart
      integration_test/mind_maps_viewport_test.dart
    )
    ;;
  prayer)
    tests=(
      integration_test/prayer_schedule_test.dart
      integration_test/prayer_reports_test.dart
      integration_test/prayer_offline_sync_test.dart
      integration_test/prayer_localized_route_test.dart
      integration_test/adhkar_qiyam_flow_test.dart
      integration_test/adhkar_qiyam_offline_sync_test.dart
      integration_test/adhkar_qiyam_localized_route_test.dart
    )
    ;;
  *)
    echo "Unknown Android integration suite: ${ANDROID_SUITE:-<unset>}" >&2
    exit 2
    ;;
esac

# A freshly booted emulator keeps optimizing packages for a while and can
# drop its ADB link while it does. Wait until boot has completed and the
# package manager answers before the first suite.
for _ in $(seq 1 60); do
  if [[ "$(adb -s emulator-5554 shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == "1" ]] &&
    adb -s emulator-5554 shell cmd package list packages >/dev/null 2>&1; then
    break
  fi
  sleep 2
done

for test_file in "${tests[@]}"; do
  if [[ ! -f "$test_file" ]]; then
    echo "Android integration test is missing: $test_file" >&2
    exit 2
  fi
  for attempt in 1 2 3; do
    if ! timeout 90s adb -s emulator-5554 wait-for-device ||
      ! adb -s emulator-5554 reverse tcp:54321 tcp:54321; then
      if [[ "$attempt" -lt 3 ]]; then
        echo "Android emulator disconnected before $test_file; resetting ADB and retrying."
        adb kill-server || true
        adb start-server || true
        continue
      fi
      echo "Android emulator unavailable before $test_file after three attempts." >&2
      exit 1
    fi
    log_file="$(mktemp)"
    set +e
    timeout --signal=INT --kill-after=15s 12m flutter drive --no-pub --publish-port --no-dds --no-start-paused \
      --dart-define="NAMAA_LOCAL_SUPABASE_PUBLISHABLE_KEY=$NAMAA_LOCAL_SUPABASE_PUBLISHABLE_KEY" \
      --dart-define="NAMAA_SUPABASE_URL=$NAMAA_STAGING_SUPABASE_URL" \
      --dart-define="NAMAA_SUPABASE_PUBLISHABLE_KEY=$NAMAA_STAGING_SUPABASE_PUBLISHABLE_KEY" \
      --dart-define="NAMAA_STAGING_TEST_USER_A_EMAIL=$NAMAA_STAGING_TEST_USER_A_EMAIL" \
      --dart-define="NAMAA_STAGING_TEST_USER_A_PASSWORD=$NAMAA_STAGING_TEST_USER_A_PASSWORD" \
      --dart-define="NAMAA_STAGING_TEST_USER_B_EMAIL=$NAMAA_STAGING_TEST_USER_B_EMAIL" \
      --dart-define="NAMAA_STAGING_TEST_USER_B_PASSWORD=$NAMAA_STAGING_TEST_USER_B_PASSWORD" \
      -d emulator-5554 \
      --driver=test_driver/integration_test.dart \
      --target="$test_file" 2>&1 | tee "$log_file"
    test_status="${PIPESTATUS[0]}"
    set -e

    if [[ "$test_status" -eq 0 ]]; then
      rm -f -- "$log_file"
      break
    fi
    # The emulator's ADB link can drop after the app has finished: the app
    # prints its own integration_test summary to logcat before the driver
    # collects it. A complete on-device pass with no failure is accepted;
    # anything less still fails or retries below.
    if grep -Eq 'Service connection disposed|Service has disappeared|device offline' "$log_file" &&
      grep -Eq 'I/flutter \([ 0-9]+\): [0-9:]+ \+[0-9]+[^:]*: All tests passed!' "$log_file" &&
      ! grep -Eq 'I/flutter \([ 0-9]+\): .*(Some tests failed|\[E\])' "$log_file"; then
      echo "::warning::Android lost the driver connection after $test_file passed on the device; accepting the on-device result."
      rm -f -- "$log_file"
      break
    fi
    if [[ "$test_status" -eq 124 || "$test_status" -eq 137 ]]; then
      echo "Android integration timed out for $test_file."
      adb -s emulator-5554 logcat -d -t 100 -s AndroidRuntime:E flutter:E DartVM:E || true
    fi

    # Maven Central or the Gradle plugin portal can refuse or drop a download
    # (429 Too Many Requests, 5xx, a reset) before anything is built; that is
    # the network, not the app: wait and build again.
    if [[ "$attempt" -lt 3 ]] &&
      grep -Eq "Could not (GET|HEAD) '.*'\\. (Received status code (429|5[0-9][0-9])|Connection reset)|Could not GET '.*' (timed out|Read timed out)" "$log_file" &&
      ! grep -Fq 'VMServiceFlutterDriver: Connected to Flutter application.' "$log_file"; then
      echo "Gradle could not download a build dependency for $test_file; retrying in $((attempt * 45)) s (attempt $attempt of 3)."
      rm -f -- "$log_file"
      sleep $((attempt * 45))
      continue
    fi
    if [[ "$attempt" -lt 3 ]] &&
      { [[ "$test_status" -eq 124 || "$test_status" -eq 137 ]] ||
        grep -Eq 'Service has disappeared|adb: device offline|device offline' "$log_file" ||
        { grep -Fq 'Failed to load' "$log_file" &&
          grep -Fq 'Failed to start Dart Development Service' "$log_file"; }; } &&
      ! grep -Fq 'VMServiceFlutterDriver: Connected to Flutter application.' "$log_file"; then
      echo "Android test service failed before $test_file started; retrying (attempt $attempt of 3)."
      rm -f -- "$log_file"
      adb -s emulator-5554 shell am force-stop com.example.namma_project || true
      adb kill-server || true
      adb start-server || true
      continue
    fi
    rm -f -- "$log_file"
    exit "$test_status"
  done
done
