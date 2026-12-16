import importlib.util
from contextlib import redirect_stdout
import io
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch


ROOT = Path(__file__).resolve().parents[3]
SPEC = importlib.util.spec_from_file_location(
    "ios_runner", ROOT / ".github/scripts/run-ios-integration.py"
)
ios_runner = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(ios_runner)


class IosResultsTest(unittest.TestCase):
    def run_main(self, status, summary=None, summary_status=0):
        completed = subprocess.CompletedProcess([], summary_status, json.dumps(summary or {}))
        with (
            patch.object(sys, "argv", ["runner", "results.xcresult", "--", "xcodebuild"]),
            patch.object(ios_runner, "run_attempt", return_value=(status, "")),
            patch.object(ios_runner.subprocess, "run", return_value=completed) as read_result,
        ):
            result = ios_runner.main()
        return result, read_result.call_count

    def test_requires_successful_nonempty_native_results(self):
        self.assertEqual(
            self.run_main(0, {"totalTestCount": 1, "passedTests": 1, "failedTests": 0}),
            (0, 1),
        )

    def test_rejects_empty_results(self):
        self.assertEqual(self.run_main(0, {"totalTestCount": 0}), (1, 1))

    def test_rejects_failed_or_skipped_results(self):
        for failures in (0, 1):
            with self.subTest(failures=failures):
                self.assertEqual(
                    self.run_main(
                        0, {"totalTestCount": 2, "passedTests": 1, "failedTests": failures}
                    ),
                    (1, 1),
                )

    def test_propagates_xcode_failure_without_retrying(self):
        output = io.StringIO()
        with redirect_stdout(output):
            result = self.run_main(
                65, {"testFailures": [{"failureText": "credential-vault assertion failed"}]}
            )
        self.assertEqual(result, (65, 1))
        self.assertIn("credential-vault assertion failed", output.getvalue())

    def test_unreadable_bundle_does_not_hide_xcode_failure(self):
        self.assertEqual(self.run_main(65, summary_status=1), (65, 1))

    def test_xcode_success_requires_readable_bundle(self):
        with patch.object(ios_runner.time, "sleep"):
            self.assertEqual(
                self.run_main(0, summary_status=1),
                (1, ios_runner.SUMMARY_READ_ATTEMPTS),
            )

    def test_timeout_cannot_pass(self):
        self.assertEqual(self.run_main(None), (124, 0))

    def test_summary_read_is_retried_before_rejecting(self):
        good = subprocess.CompletedProcess(
            [], 0, json.dumps({"totalTestCount": 1, "passedTests": 1, "failedTests": 0})
        )
        bad = subprocess.CompletedProcess([], 1, "")
        with (
            patch.object(sys, "argv", ["runner", "results.xcresult", "--", "xcodebuild"]),
            patch.object(ios_runner, "run_attempt", return_value=(0, "")),
            patch.object(ios_runner.time, "sleep"),
            patch.object(ios_runner.subprocess, "run", side_effect=[bad, bad, good]) as read,
        ):
            self.assertEqual(ios_runner.main(), 0)
        self.assertEqual(read.call_count, 3)

    def test_unreadable_summary_still_fails_after_retries(self):
        bad = subprocess.CompletedProcess([], 1, "")
        with (
            patch.object(sys, "argv", ["runner", "results.xcresult", "--", "xcodebuild"]),
            patch.object(ios_runner, "run_attempt", return_value=(0, "")),
            patch.object(ios_runner.time, "sleep"),
            patch.object(ios_runner.subprocess, "run", return_value=bad) as read,
        ):
            self.assertEqual(ios_runner.main(), 1)
        self.assertEqual(read.call_count, ios_runner.SUMMARY_READ_ATTEMPTS)


class IosUnkillableProcessTest(unittest.TestCase):
    def test_process_that_survives_sigkill_does_not_hang_the_runner(self):
        class Wedged:
            pid = 4242
            stdout = iter(())
            waits = []

            def wait(self, timeout=None):
                # A process stuck inside the simulator never exits.
                self.waits.append(timeout)
                raise subprocess.TimeoutExpired("xcodebuild", timeout)

        process = Wedged()
        signals = []
        with (
            patch.object(ios_runner.subprocess, "Popen", return_value=process),
            patch.object(ios_runner.signal, "SIGKILL", 9, create=True),
            patch.object(
                ios_runner.os, "killpg", create=True,
                side_effect=lambda pid, sig: signals.append(sig),
            ),
        ):
            result = ios_runner.run_attempt(["xcodebuild"], timeout_seconds=1)
        self.assertEqual(result, (None, ""))
        self.assertEqual(signals, [ios_runner.signal.SIGTERM, 9])
        # Every wait is bounded: the attempt, the SIGTERM grace and SIGKILL.
        self.assertEqual(process.waits, [1, 10, ios_runner.KILL_GRACE_SECONDS])


class IosBuildTest(unittest.TestCase):
    def run_build(self, status):
        command = ["xcodebuild", "build-for-testing"]
        with (
            patch.object(sys, "argv", ["runner", "--build-only", "--", *command]),
            patch.object(ios_runner, "run_attempt", return_value=(status, "")) as attempt,
            patch.object(ios_runner, "read_result_summary") as read_results,
        ):
            result = ios_runner.main()
        attempt.assert_called_once_with(command, timeout_seconds=25 * 60)
        read_results.assert_not_called()
        return result

    def test_build_success_does_not_claim_xctest_results(self):
        self.assertEqual(self.run_build(0), 0)

    def test_build_failure_stops_before_xctest(self):
        self.assertEqual(self.run_build(65), 65)

    def test_build_timeout_is_a_failure(self):
        self.assertEqual(self.run_build(None), 124)


class AndroidRetryTest(unittest.TestCase):
    def run_probe(self, scenario):
        bash = (
            r"C:\Program Files\Git\bin\bash.exe"
            if os.name == "nt"
            else shutil.which("bash")
        )
        if not bash or not Path(bash).is_file():
            self.skipTest("Bash is unavailable")
        with tempfile.TemporaryDirectory(prefix="namaa_ci_probe_") as directory:
            probe = Path(directory)
            def bash_path(path):
                value = path.as_posix()
                return "/" + value[0].lower() + value[2:] if os.name == "nt" else value

            scripts = {
                # A booted emulator answers getprop sys.boot_completed with 1.
                "adb": 'if [[ "$*" == *getprop* ]]; then echo 1; fi\nexit 0\n',
                "timeout": 'while [[ "$1" == -* ]]; do shift; done\nshift\n"$@"\n',
                # The download retry waits; the probe does not.
                "sleep": "exit 0\n",
                "flutter": '''echo "$*" >> "$PROBE_CALLS"
if [[ ! -f "$PROBE_MARKER" ]]; then
  touch "$PROBE_MARKER"
  if [[ "$PROBE_SCENARIO" != startup-kill && "$PROBE_SCENARIO" != maven-429 ]]; then
    echo 'VMServiceFlutterDriver: Connected to Flutter application.'
  fi
  if [[ "$PROBE_SCENARIO" == maven-429 ]]; then
    echo "> Could not GET 'https://repo.maven.apache.org/maven2/x.pom'. Received status code 429 from server: Too Many Requests"
    echo 'BUILD FAILED in 19s'
    exit 1
  fi
  if [[ "$PROBE_SCENARIO" == assertion ]]; then
    echo 'Failure Details: assertion failed'
    exit 1
  fi
  if [[ "$PROBE_SCENARIO" == driver-drop ]]; then
    echo 'I/flutter ( 4681): 00:03 +2: All tests passed!'
    echo 'getIsolate: (-32000) Service connection disposed'
    echo 'adb: device offline'
    exit 255
  fi
  if [[ "$PROBE_SCENARIO" == driver-drop-failed ]]; then
    echo 'I/flutter ( 4681): 00:03 +1 -1: two devices converge [E]'
    echo 'I/flutter ( 4681): 00:03 +1 -1: Some tests failed.'
    echo 'getIsolate: (-32000) Service connection disposed'
    exit 255
  fi
  exit 137
fi
echo 'All tests passed'
''',
            }
            for name, contents in scripts.items():
                stub = probe / name
                stub.write_text("#!/usr/bin/env bash\n" + contents, encoding="utf-8")
                stub.chmod(0o755)
            env = dict(os.environ)
            env.update(
                ANDROID_SUITE="tasks",
                PROBE_BIN=bash_path(probe),
                PROBE_CALLS=bash_path(probe / "calls"),
                PROBE_MARKER=bash_path(probe / "marker"),
                PROBE_SCRIPT=bash_path(ROOT / ".github/scripts/run-android-integration.sh"),
                PROBE_SCENARIO=scenario,
            )
            for name in (
                "LOCAL_SUPABASE_PUBLISHABLE_KEY", "STAGING_SUPABASE_URL",
                "STAGING_SUPABASE_PUBLISHABLE_KEY", "STAGING_TEST_USER_A_EMAIL",
                "STAGING_TEST_USER_A_PASSWORD", "STAGING_TEST_USER_B_EMAIL",
                "STAGING_TEST_USER_B_PASSWORD",
            ):
                env["NAMAA_" + name] = "probe"
            result = subprocess.run(
                [bash, "-c", 'export PATH="$PROBE_BIN:$PATH"; exec bash "$PROBE_SCRIPT"'],
                cwd=ROOT, env=env, capture_output=True, text=True, timeout=90,
            )
            calls_file = probe / "calls"
            self.assertTrue(calls_file.is_file(), result.stdout + result.stderr)
            calls = calls_file.read_text().splitlines()
        return result, calls

    def test_sigkill_before_test_retries_once_then_runs_suite(self):
        result, calls = self.run_probe("startup-kill")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(len(calls), 12)
        self.assertEqual(calls[0], calls[1])

    def test_refused_dependency_download_is_retried_then_runs_suite(self):
        result, calls = self.run_probe("maven-429")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(len(calls), 12)
        self.assertEqual(calls[0], calls[1])
        self.assertIn("could not download a build dependency", result.stdout)

    def test_real_test_failure_is_not_retried(self):
        result, calls = self.run_probe("assertion")
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        self.assertEqual(len(calls), 1)

    def test_driver_drop_after_on_device_pass_is_accepted(self):
        result, calls = self.run_probe("driver-drop")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertEqual(len(calls), 11)
        self.assertIn("accepting the on-device result", result.stdout)

    def test_driver_drop_after_on_device_failure_still_fails(self):
        result, calls = self.run_probe("driver-drop-failed")
        self.assertEqual(result.returncode, 255, result.stdout + result.stderr)
        self.assertEqual(len(calls), 1)

    def test_timeout_after_test_started_is_not_retried(self):
        result, calls = self.run_probe("test-kill")
        self.assertEqual(result.returncode, 137, result.stdout + result.stderr)
        self.assertEqual(len(calls), 1)


class TodaySuiteSelectionTest(unittest.TestCase):
    def test_android_today_suites_are_selected_once_in_existing_group(self):
        script = (ROOT / ".github/scripts/run-android-integration.sh").read_text()
        group = script.split("  habits-today)", 1)[1].split("    ;;", 1)[0]
        for suite in ("today_dashboard", "today_sync"):
            self.assertEqual(group.count(f"integration_test/{suite}_test.dart"), 1)
        self.assertIn('Unknown Android integration suite:', script)
        self.assertIn('VMServiceFlutterDriver: Connected to Flutter application.', script)

    def test_ios_today_suite_names_map_to_existing_xctest_harness(self):
        workflow = (ROOT / ".github/workflows/foundation-ci.yml").read_text()
        self.assertIn("bash .github/scripts/run-ios-integration-group.sh", workflow)
        group_runner = (ROOT / ".github/scripts/run-ios-integration-group.sh").read_text()
        today = group_runner.split("  today)", 1)[1].split("    ;;", 1)[0]
        for suite in ("today-dashboard", "today-sync"):
            self.assertIn(suite, today)
        self.assertIn(
            'tasks-*|habits-*|mind-maps-*|today-*|focus-*|projects-*|overview-*|prayer-*|adhkar-qiyam-*)', group_runner)
        self.assertIn('run-ios-integration.py "$result_bundle"', group_runner)
        self.assertIn('CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=-', group_runner)
        self.assertIn('stabilizeNativeIosSemantics(binding)', group_runner)
        runner = (ROOT / ".github/scripts/run-ios-integration.py").read_text()
        self.assertIn('totalTestCount', runner)
        self.assertIn('passedTests', runner)


class PrayerSuiteRegistrationTest(unittest.TestCase):
    def test_android_and_ios_register_every_prayer_entry_once(self):
        android = (ROOT / ".github/scripts/run-android-integration.sh").read_text()
        ios = (ROOT / ".github/scripts/run-ios-integration-group.sh").read_text()
        android_group = android.split("  prayer)", 1)[1].split("    ;;", 1)[0]
        ios_group = ios.split("  prayer)", 1)[1].split("    ;;", 1)[0]
        for suite in ("schedule", "reports", "offline-sync", "localized-route"):
            file = f"integration_test/prayer_{suite.replace('-', '_')}_test.dart"
            self.assertTrue((ROOT / file).is_file(), file)
            self.assertEqual(android_group.count(file), 1, file)
            self.assertEqual(ios_group.count(f"prayer-{suite}"), 1, suite)

    def test_android_and_ios_register_every_adhkar_qiyam_entry_once(self):
        android = (ROOT / ".github/scripts/run-android-integration.sh").read_text()
        ios = (ROOT / ".github/scripts/run-ios-integration-group.sh").read_text()
        android_group = android.split("  prayer)", 1)[1].split("    ;;", 1)[0]
        # iOS runs them in their own group, apart from Prayer's files.
        ios_group = ios.split("  adhkar-qiyam)", 1)[1].split("    ;;", 1)[0]
        ios_prayer = ios.split("  prayer)", 1)[1].split("    ;;", 1)[0]
        self.assertNotIn("adhkar-qiyam", ios_prayer)
        for suite in ("flow", "offline-sync", "localized-route"):
            file = f"integration_test/adhkar_qiyam_{suite.replace('-', '_')}_test.dart"
            self.assertTrue((ROOT / file).is_file(), file)
            self.assertEqual(android_group.count(file), 1, file)
            self.assertEqual(ios_group.count(f"adhkar-qiyam-{suite}"), 1, suite)
            # The iOS suite name maps back to the same file.
            self.assertEqual(f"adhkar_qiyam_{suite.replace('-', '_')}", file[len("integration_test/"):-len("_test.dart")])

    def test_ios_gives_the_hosted_adhkar_qiyam_sync_the_prayer_sync_treatment(self):
        ios = (ROOT / ".github/scripts/run-ios-integration-group.sh").read_text()
        # The hosted two-device sync runs against the non-production staging
        # environment with the longer XCTest allowance, like Prayer's.
        self.assertIn(
            'if [[ "$suite" == prayer-offline-sync || '
            '"$suite" == adhkar-qiyam-offline-sync ||\n'
            '        "$suite" == focus-offline-sync ]]; then',
            ios,
        )
        self.assertIn("--dart-define=NAMAA_SUPABASE_ENV=non-production", ios)
        self.assertIn("test_allowance=600", ios)

    def test_android_and_ios_register_every_focus_entry_once(self):
        android = (ROOT / ".github/scripts/run-android-integration.sh").read_text()
        ios = (ROOT / ".github/scripts/run-ios-integration-group.sh").read_text()
        android_group = android.split("  tasks)", 1)[1].split("    ;;", 1)[0]
        ios_group = ios.split("  tasks)", 1)[1].split("    ;;", 1)[0]
        for suite in ("flow", "offline-sync", "localized-route"):
            file = f"integration_test/focus_{suite.replace('-', '_')}_test.dart"
            self.assertTrue((ROOT / file).is_file(), file)
            self.assertEqual(android_group.count(file), 1, file)
            self.assertEqual(android.count(file), 1, file)
            self.assertEqual(ios_group.count(f"focus-{suite}"), 1, suite)
            self.assertEqual(ios.count(f"focus-{suite}"), 1 + (suite == "offline-sync"), suite)

    def test_android_and_ios_register_every_projects_entry_once(self):
        android = (ROOT / ".github/scripts/run-android-integration.sh").read_text()
        ios = (ROOT / ".github/scripts/run-ios-integration-group.sh").read_text()
        android_group = android.split("  tasks)", 1)[1].split("    ;;", 1)[0]
        ios_group = ios.split("  tasks)", 1)[1].split("    ;;", 1)[0]
        for suite in ("flow", "map-pair", "offline-sync"):
            file = f"integration_test/projects_{suite.replace('-', '_')}_test.dart"
            self.assertTrue((ROOT / file).is_file(), file)
            self.assertEqual(android_group.count(file), 1, file)
            self.assertEqual(android.count(file), 1, file)
            self.assertEqual(ios_group.count(f"projects-{suite}"), 1, suite)
            self.assertEqual(ios.count(f"projects-{suite}"), 1, suite)

    def test_ios_gives_the_hosted_focus_sync_the_prayer_sync_treatment(self):
        ios = (ROOT / ".github/scripts/run-ios-integration-group.sh").read_text()
        treatment = ios.split("if [[ \"$suite\" == prayer-offline-sync", 1)[1].split("\n  fi\n", 1)[0]
        self.assertIn('"$suite" == focus-offline-sync ]]; then', treatment)
        self.assertIn("--dart-define=NAMAA_SUPABASE_ENV=non-production", treatment)
        self.assertIn("test_allowance=600", treatment)

    def test_unknown_android_suite_fails_before_running(self):
        bash = r"C:\Program Files\Git\bin\bash.exe" if os.name == "nt" else shutil.which("bash")
        if not bash or not Path(bash).is_file():
            self.skipTest("Bash is unavailable")
        result = subprocess.run(
            [bash, ".github/scripts/run-android-integration.sh"], cwd=ROOT,
            env={**os.environ, "ANDROID_SUITE": "prayer-typo"},
            capture_output=True, text=True,
        )
        self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
        self.assertIn("Unknown Android integration suite", result.stderr)


if __name__ == "__main__":
    unittest.main()
