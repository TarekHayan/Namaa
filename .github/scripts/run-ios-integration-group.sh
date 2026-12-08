#!/usr/bin/env bash
# Run one feature group of iOS integration files on one booted simulator.
#
# The job sets up Flutter, boots the simulator and does the full native build
# once. Each file then gets its own entry point, an incremental build (only
# Dart recompiles: the Flutter Run Script phase is alwaysOutOfDate) and its own
# XCTest launch, with the app and Keychain cleared in between, so files stay as
# isolated as when each had a job of its own. Every file runs even after a
# failure, and the summary lists all failing files at once.
#
# Env: IOS_GROUP, IOS_DEVICE_ID, NAMAA_STAGING_* secrets.
# Optional IOS_SUITES: comma-separated suite names to run within the group.
set -euo pipefail

case "${IOS_GROUP:-}" in
  foundation)
    suites=(migration offline platform sync staging-supabase)
    ;;
  tasks)
    suites=(tasks-offline-sync tasks-completion-sync tasks-checklist-history tasks-localized-route
      focus-flow focus-offline-sync focus-localized-route)
    ;;
  habits)
    suites=(habits-offline-sync habits-streak-history habits-edit-delete habits-localized-route)
    ;;
  mind-maps)
    suites=(mind-maps-library mind-maps-editor mind-maps-task-link mind-maps-viewport
      mind-maps-offline-sync mind-maps-localized-route mind-maps-staging-sync)
    ;;
  today)
    suites=(today-dashboard today-sync)
    ;;
  prayer)
    suites=(prayer-schedule prayer-reports prayer-offline-sync prayer-localized-route)
    ;;
  adhkar-qiyam)
    suites=(adhkar-qiyam-flow adhkar-qiyam-offline-sync adhkar-qiyam-localized-route)
    ;;
  *)
    echo "Unknown iOS integration group: ${IOS_GROUP:-<unset>}" >&2
    exit 2
    ;;
esac

if [[ -n "${IOS_SUITES:-}" ]]; then
  selection="${IOS_SUITES// /}"
  if [[ -z "$selection" || "$selection" == ,* || "$selection" == *, || "$selection" == *,,* ]]; then
    echo "Invalid iOS suite selection: IOS_SUITES=$IOS_SUITES" >&2
    exit 2
  fi
  IFS=',' read -r -a wanted <<< "$selection"
  selected=()
  for want in "${wanted[@]}"; do
    found=false
    for suite in "${suites[@]}"; do
      if [[ "$suite" == "$want" ]]; then
        found=true
        break
      fi
    done
    if [[ "$found" == false ]]; then
      echo "Unknown iOS integration suite for group $IOS_GROUP: $want" >&2
      exit 2
    fi
  done
  for suite in "${suites[@]}"; do
    for want in "${wanted[@]}"; do
      if [[ "$suite" == "$want" ]]; then
        selected+=("$suite")
        break
      fi
    done
  done
  suites=("${selected[@]}")
fi

suite_file() {
  case "$1" in
    migration|offline|platform|sync|staging-supabase)
      echo "integration_test/foundation_${1//-/_}_test.dart"
      ;;
    tasks-*|habits-*|mind-maps-*|today-*|focus-*|prayer-*|adhkar-qiyam-*)
      echo "integration_test/${1//-/_}_test.dart"
      ;;
    *) echo "Unknown iOS integration suite: $1" >&2; return 2 ;;
  esac
}

for suite in "${suites[@]}"; do
  test_file="$(suite_file "$suite")"
  if [[ ! -f "$test_file" ]]; then
    echo "iOS integration test is missing: $test_file" >&2
    exit 2
  fi
done

staging_defines=(
  --dart-define="NAMAA_SUPABASE_URL=$NAMAA_STAGING_SUPABASE_URL"
  --dart-define="NAMAA_SUPABASE_PUBLISHABLE_KEY=$NAMAA_STAGING_SUPABASE_PUBLISHABLE_KEY"
  --dart-define="NAMAA_STAGING_TEST_USER_A_EMAIL=$NAMAA_STAGING_TEST_USER_A_EMAIL"
  --dart-define="NAMAA_STAGING_TEST_USER_A_PASSWORD=$NAMAA_STAGING_TEST_USER_A_PASSWORD"
  --dart-define="NAMAA_STAGING_TEST_USER_B_EMAIL=$NAMAA_STAGING_TEST_USER_B_EMAIL"
  --dart-define="NAMAA_STAGING_TEST_USER_B_PASSWORD=$NAMAA_STAGING_TEST_USER_B_PASSWORD"
)
# Xcode logs can include the encoded Dart defines from Generated.xcconfig.
python3 - "${staging_defines[@]}" <<'PY'
import base64, sys
for argument in sys.argv[1:]:
    value = argument.removeprefix('--dart-define=')
    print('::add-mask::' + base64.b64encode(value.encode()).decode())
PY

bundle_id="com.example.nammaProject"
work="$PWD/build/ios_integration"
mkdir -p "$work"
# Every simctl call is bounded. A wedged CoreSimulator service once left
# `simctl shutdown` waiting forever after a file had already timed out, which
# held the foundation group until the 125-minute step limit (run 44562890666).
SIMCTL_LIMIT_SECONDS="${NAMAA_IOS_SIMCTL_LIMIT_SECONDS:-120}"

# bounded OUTPUT COMMAND...: runs COMMAND with its output in OUTPUT and kills
# it after SIMCTL_LIMIT_SECONDS. Returns 124 when it had to be killed.
bounded() {
  local output="$1"
  shift
  "$@" >"$output" 2>&1 &
  local pid=$!
  ( sleep "$SIMCTL_LIMIT_SECONDS"; kill -9 "$pid" ) >/dev/null 2>&1 &
  local watchdog=$!
  local status=0
  wait "$pid" || status=$?
  if kill -0 "$watchdog" 2>/dev/null; then
    kill "$watchdog" >/dev/null 2>&1 || true
  elif [[ "$status" -ne 0 ]]; then
    echo "::warning::'$*' did not finish within ${SIMCTL_LIMIT_SECONDS}s; abandoned it."
    status=124
  fi
  wait "$watchdog" 2>/dev/null || true
  return "$status"
}

# After a hang, xcodebuild and the simulator can stay wedged and stall every
# later file. Kill leftovers and restart the simulator before going on. When
# the shutdown itself hangs, the CoreSimulator service is restarted too.
recover_simulator() {
  pkill -9 -x xcodebuild >/dev/null 2>&1 || true
  local status=0
  bounded /dev/null xcrun simctl shutdown "$IOS_DEVICE_ID" || status=$?
  if [[ "$status" -eq 124 ]]; then
    pkill -9 -f CoreSimulatorService >/dev/null 2>&1 || true
  fi
  bounded /dev/null xcrun simctl boot "$IOS_DEVICE_ID" || true
}

# XCTest reports only the first line of a Flutter failure. Print the
# app's own Flutter messages from the simulator log into the job log
# (where GitHub masks secrets) so the full exception is visible. Result
# bundles are not uploaded: this repository is public.
print_flutter_log() {
  echo "::group::Flutter log from the simulator for $1"
  local log_file="$work/flutter-log.txt"
  bounded "$log_file" xcrun simctl spawn "$IOS_DEVICE_ID" log show --style compact --last 15m \
    --predicate 'process == "Runner" AND eventMessage CONTAINS "flutter:"' || true
  tail -n 400 "$log_file" 2>/dev/null || true
  echo "::endgroup::"
}

failed=()

for suite in "${suites[@]}"; do
  test_file="$(suite_file "$suite")"
  echo "::group::iOS $IOS_GROUP / $suite ($test_file)"
  suite_defines=("${staging_defines[@]}")
  # XCTest's per-test allowance also covers app launch. The hosted two-device
  # Focus, Prayer and Adhkar/Qiyam syncs make many round trips to staging (Prayer
  # takes 3.5-4 minutes on every desktop target), so 300 s leaves them no
  # margin on a slow simulator.
  test_allowance=300
  if [[ "$suite" == prayer-offline-sync || "$suite" == adhkar-qiyam-offline-sync ||
        "$suite" == focus-offline-sync ]]; then
    suite_defines+=(--dart-define=NAMAA_SUPABASE_ENV=non-production)
    test_allowance=600
  fi
  # XCTest can activate native accessibility after the first test begins.
  # Establish it before testWidgets records its semantics-handle baseline.
  # The entry point path stays fixed, so Generated.xcconfig does not change
  # between files and only Dart is rebuilt.
  cat > "$work/entrypoint.dart" <<DART
import 'package:integration_test/integration_test.dart';

import '../../$test_file' as scenario;
import '../../test/support/native_ios_test_binding.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  stabilizeNativeIosSemantics(binding);
  scenario.main();
}
DART
  status=0
  flutter build ios --simulator --debug --no-codesign --no-pub --config-only \
    "${suite_defines[@]}" --target=build/ios_integration/entrypoint.dart || status=$?
  if [[ "$status" -eq 0 ]]; then
    python3 .github/scripts/run-ios-integration.py --build-only -- \
      xcodebuild -quiet build-for-testing -workspace ios/Runner.xcworkspace -scheme Runner \
      -configuration Debug -sdk iphonesimulator \
      -destination "id=$IOS_DEVICE_ID" \
      -derivedDataPath "$work/DerivedData" \
      CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- ONLY_ACTIVE_ARCH=YES || status=$?
    if [[ "$status" -eq 124 ]]; then
      recover_simulator
    fi
  fi
  # A run that produced no result before its time limit (a wedged simulator)
  # is retried once on a restarted simulator. Real failures are not retried.
  for test_attempt in 1 2; do
    [[ "$status" -eq 0 ]] || break
    # Start each file from a clean app container and Keychain, as a fresh
    # simulator did when every file had a job of its own.
    bounded /dev/null xcrun simctl uninstall "$IOS_DEVICE_ID" "$bundle_id" || true
    bounded /dev/null xcrun simctl keychain "$IOS_DEVICE_ID" reset || true
    result_bundle="$work/results-$suite.xcresult"
    rm -rf "$result_bundle"
    # Native XCTest receives Dart results through the integration_test plugin;
    # it does not wait for discovery of a debugger VM-service URI.
    # Ad-hoc simulator signing preserves the host app's Keychain identity.
    python3 .github/scripts/run-ios-integration.py "$result_bundle" -- \
      xcodebuild -quiet test-without-building -workspace ios/Runner.xcworkspace -scheme Runner \
      -configuration Debug -sdk iphonesimulator \
      -derivedDataPath "$work/DerivedData" \
      -destination "id=$IOS_DEVICE_ID" -parallel-testing-enabled NO \
      -only-testing:RunnerTests/RunnerTests/testFlutterIntegration \
      -test-timeouts-enabled YES -default-test-execution-time-allowance "$test_allowance" \
      -maximum-test-execution-time-allowance 600 \
      -resultBundlePath "$result_bundle" CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=- ONLY_ACTIVE_ARCH=YES \
      || status=$?
    if [[ "$status" -ne 124 ]]; then
      break
    fi
    recover_simulator
    if [[ "$test_attempt" -eq 1 ]]; then
      echo "::warning::$test_file produced no result within its time limit; restarted the simulator and retrying once."
      status=0
    fi
  done
  echo "::endgroup::"
  if [[ "$status" -ne 0 ]]; then
    print_flutter_log "$suite"
    echo "::error title=iOS $suite failed::$test_file exited with status $status"
    failed+=("$suite")
  else
    echo "iOS $suite passed."
  fi
done

if [[ "${#failed[@]}" -gt 0 ]]; then
  echo "iOS group $IOS_GROUP: ${#failed[@]} of ${#suites[@]} files failed: ${failed[*]}" >&2
  exit 1
fi
echo "iOS group $IOS_GROUP: all ${#suites[@]} files passed."
