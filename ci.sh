#!/usr/bin/env bash
# Runs the Maestro flows on the CI emulator. Called by .github/workflows/maestro.yml.
set -uo pipefail
cd "$(dirname "$0")"
OUT="${OUT:-$PWD/screenshots}"

APP_ID=$(grep -oP 'applicationId\s*=\s*"\K[^"]+' ../../android/app/build.gradle.kts)
[ -n "$APP_ID" ] || { echo "applicationId not found"; exit 1; }
adb install -r ../../build/app/outputs/flutter-apk/app-debug.apk || exit 1
# A slow CI emulator raises "Pixel Launcher isn't responding", which covers the app.
adb shell settings put global hide_error_dialogs 1
adb shell am broadcast -a android.intent.action.CLOSE_SYSTEM_DIALOGS
# A popup already on screen survives both lines above; stopping the launcher closes it.
adb shell am force-stop com.google.android.apps.nexuslauncher

flows=(login_negative register_validation)
if [ -n "${TEST_USER_EMAIL:-}" ] && [ -n "${TEST_USER_PASSWORD:-}" ]; then
  flows+=(login tabs logout)
  # The session flow writes real rows, so it needs an explicit opt-in.
  [ "${DEDICATED_ACCOUNT:-}" = "yes" ] && flows+=(camera_only_session qa_feedback)
else
  echo "::warning::MAESTRO_TEST_EMAIL / MAESTRO_TEST_PASSWORD not set - running signed-out flows only."
fi

mkdir -p "$OUT"
failed=()
for f in "${flows[@]}"; do
  echo "::group::$f"
  # shortcut: reports only for signed-out flows, which never get the password (the files are public);
  # add the others once a report from a signed-in run is shown to hold no credentials.
  case $f in
    login_negative | register_validation) args=(--format html --output "$OUT/report-$f.html") ;;
    *) args=(
      -e TEST_USER_EMAIL="${TEST_USER_EMAIL:-}"
      -e TEST_USER_PASSWORD="${TEST_USER_PASSWORD:-}"
      -e CONFIRM_DEDICATED_ACCOUNT="${DEDICATED_ACCOUNT:-no}"
    ) ;;
  esac
  adb logcat -c 2>/dev/null
  maestro test -e APP_ID="$APP_ID" "${args[@]}" \
    "flows/$f.yaml" || {
      failed+=("$f")
      # What was on screen, as text: safe where a screenshot is not (secrets are masked, emails cut here).
      echo "--- screen when $f failed"
      maestro hierarchy 2>/dev/null |
        grep -oE '"(accessibilityText|text|hintText|resource-id|enabled|checked|bounds)" *: *"[^"]+"' |
        grep -vE '"enabled" *: *"true"|"checked" *: *"false"' |
        sed -E 's/[[:alnum:]._%+-]+@[[:alnum:].-]+/<email>/g' | head -300
      # signed-in screens can show the typed email and the artifact is public
      case $f in login_negative | register_validation) adb exec-out screencap -p > "$OUT/$f.png" ;; esac
    }
  # A passing session can still hide a camera fight, so list camera errors from the device log.
  if [ "$f" = camera_only_session ]; then
    echo "--- camera errors in the device log during $f"
    adb logcat -d 2>/dev/null |
      grep -iE "CameraException|CameraEmotionProbe|CAMERA_IN_USE|camera.*(already|in) use|ERROR_CAMERA|MAX_CAMERAS|CameraAccessException|Broken pipe.*camera|camera.*(failed|disconnected)" |
      sed -E 's/[[:alnum:]._%+-]+@[[:alnum:].-]+/<email>/g' | head -40
    echo "--- end of camera errors"
  fi
  # The debug build logs a layout that does not fit; report it, it does not fail the flow.
  adb logcat -d 2>/dev/null | grep -F "overflowed by" | sed -E "s/^.*(A Render)/overflow in $f: /" | head -10
  echo "::endgroup::"
done

echo "--- QA TEMP: posted notifications"
adb shell dumpsys notification --noredact 2>/dev/null | grep -A14 "NotificationRecord.*$APP_ID" | grep -E "NotificationRecord|icon=" | sed -E 's/[[:alnum:]._%+-]+@[[:alnum:].-]+/<email>/g' | head -20
echo "--- QA TEMP: rotate the device with the app in front"
adb shell settings put system accelerometer_rotation 0
adb shell settings put system user_rotation 1
sleep 5
adb shell dumpsys window 2>/dev/null | grep -E "mCurrentFocus|mCurrentRotation|mLastOrientation|mRotation=" | head -8
adb exec-out screencap -p > /tmp/rot.png; file /tmp/rot.png
adb shell settings put system user_rotation 0
find "$HOME/.maestro" . ../.. -maxdepth 7 -name "qa-*.png" -exec cp -t "$OUT" {} +
echo "--- QA TEMP files"; ls "$OUT"; find / -name "qa-live*" 2>/dev/null | head -3
echo "--- QA TEMP: release build keeps the notification icon"
( cd ../.. && flutter build apk --release --target-platform android-x64 2>&1 | tail -3 &&
  "$(ls -d "$ANDROID_HOME"/build-tools/*/ | tail -1)aapt2" dump resources build/app/outputs/flutter-apk/app-release.apk | grep -A3 "ic_stat_meds" )
echo "ran: ${flows[*]}"
[ ${#failed[@]} -eq 0 ] || { echo "::error::Maestro flows failed: ${failed[*]}"; exit 1; }
