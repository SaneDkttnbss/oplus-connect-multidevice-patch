# Changelog

## v1.0.1 — 2026-12-24

- Flattened repository layout for easier review and GitHub web upload.
- Clarified unofficial status, allowed use and redistribution boundaries in README.
- Updated script paths to match the flat repository layout.

## v1.0.0 — 2026-12-24

Initial public release.

- Added PC-side `devicespace.exe` byte patches for phone + tablet simultaneous connection.
- Added PC-side `app.asar` screen synergy v2 patches (missing `deviceId` fallbacks).
- Added PowerShell patcher with auto-detection, SHA256/byte verification, check/apply/revert modes.
- Added automatic original backup under `%ProgramData%\OPlusConnectMultiDevicePatch\backup\original\`.
- Added one-click `apply.bat` / `restore.bat` with hidden elevated child and auto-close.
- Added technical notes and sanitized verification notes.