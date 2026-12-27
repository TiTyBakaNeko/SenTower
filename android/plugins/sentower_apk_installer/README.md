# SenTowerApkInstaller (Godot 4 v2 Android Plugin)

Lightweight native Android plugin exposing the `SenTowerApkInstaller` singleton to GDScript for safe in-app APK updates (Android 7.0+ `FileProvider` + Android 8.0+ `REQUEST_INSTALL_PACKAGES`).

## Exposed Methods

- `canRequestPackageInstalls() -> boolean`
- `openUnknownSourcesSettings() -> boolean`
- `installApk(absPath: String) -> String` (JSON payload: `{"ok": bool, "code": "...", "message": "...", "uri": "content://..."}`)

## Build & Inject (No Gradle Needed)

```bash
python tools/inject_android_installer.py --apk build/SenTower-v1.1.0.apk --env-file /path/to/sentower-release.env
```

The script compiles `src/cn/tityneko/sentower/ApkInstallerPlugin.java` against `android.jar` and minimal compile-only stubs, emits `classes14.dex` via Android SDK `d8`, injects the plugin `meta-data` and ensures `INTERNET` / `REQUEST_INSTALL_PACKAGES` permissions in binary `AndroidManifest.xml` (while repairing duplicate `InitializationProvider` authorities if produced by the Godot 4.8 CLI exporter), then runs `zipalign` and `apksigner` (v2/v3).
