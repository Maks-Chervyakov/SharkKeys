# SharkKeys

SharkKeys is a small macOS menu bar app for remapping external mouse side buttons to macOS shortcuts.

It was built for an Attack Shark X6 connected through a 2.4 GHz USB dongle, but calibration stores the device identity per binding, so other external mice can be configured too.

## Features

- Menu bar app with a settings window.
- Detects external HID mice connected over USB dongles.
- Calibrates two side-button bindings.
- Supports Copy, Paste, Back, Forward, and custom hotkeys.
- Requests macOS Accessibility and Input Monitoring permissions.
- Optional launch at login.

## Build And Run

```bash
./script/build_and_run.sh --verify
```

The script builds the SwiftPM executable, stages `dist/SharkKeys.app`, launches it, and verifies the process.

## Setup

1. Launch SharkKeys.
2. Open `Settings` from the menu bar item.
3. Click `Request Permissions` and grant Accessibility/Input Monitoring.
4. Use `Calibrate` for each side button.
5. Pick the action for each binding.

## Notes

This is a local ad-hoc macOS app. It is not App Store packaged or notarized.
