# 06 — Android Platform

## Manifest essentials
- Permissions: `INTERNET`, `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE` (maxSdk 29), `MANAGE_EXTERNAL_STORAGE` (tools:ignore ScopedStorage).
- Features: gamepad & touchscreen `required=false`.
- `<queries>` packages: xyz.aethersx2.android, org.dolphinemu.dolphinemu, org.ppsspp.ppsspp, org.ppsspp.ppssppgold,
  com.fastemulator.gba, com.retroarch.aarch64, com.retroarch. (For the Android Apps tab also `QUERY_ALL_PACKAGES` or a LAUNCHER intent query.)
- Application: label AION, `requestLegacyExternalStorage=true`, `enableOnBackInvokedCallback=true`.
- Activity: `launchMode=singleTask`, `screenOrientation=sensorLandscape`, `stateNotNeeded`, big configChanges list, hardwareAccelerated.
- Intent filters: `MAIN/LAUNCHER` and `MAIN/HOME/DEFAULT` (lets AION be chosen as default home launcher).
- Keep the template's `flutterEmbedding=2` meta-data and Flutter themes (LaunchTheme/NormalTheme).

## Notes
- Android 11+ needs the user to grant "All files access" in system settings (permission_handler opens it).
- SAF fallback for restricted SD cards (see 03).
- minSdk: raise to 24+ as required by plugins.
