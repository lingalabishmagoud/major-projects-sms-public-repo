# Phase 1 Research: Wireless Device Deployment

## Objective
Determine the steps to connect a physical device wirelessly and deploy Flutter applications to it on a Windows environment.

## Findings
1. **Android Wireless Debugging**: 
   - Android 11+ supports wireless debugging directly via Developer Options.
   - Requires pairing using `adb pair <IP>:<PORT>` and the pairing code.
   - Requires connecting using `adb connect <IP>:<PORT>`.
2. **Flutter Device Recognition**:
   - Once connected via ADB, `flutter devices` will list the wireless device.
   - Apps can be deployed using `flutter run -d <device_id>`.
3. **Sequential Deployment**:
   - To deploy multiple apps, they can be run sequentially. Once the app starts on the device, the debugger can be detached (or stopped), leaving the app installed.
   - Alternatively, `flutter install` builds and installs the release/debug apk without attaching the debugger.

## Conclusion
The plan will involve a checkpoint for the user to pair their device, followed by deploying each of the three apps (Student, Teacher, Admin) sequentially.
