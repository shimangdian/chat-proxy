# Errors

## [ERR-20260429-001] flutter_fvm_cache_permission

**Logged**: 2026-04-29T16:55:00+08:00
**Priority**: medium
**Status**: resolved
**Area**: infra

### Summary
Default `flutter` command points to FVM Flutter 3.7.12, whose cached Dart SDK is owned by root and cannot be renamed during tool startup.

### Error
```text
mv: rename /Users/heiwawa/fvm/versions/3.7.12/bin/cache/dart-sdk to /Users/heiwawa/fvm/versions/3.7.12/bin/cache/dart-sdk.old: Permission denied
```

### Context
- Command attempted: `flutter --version` and `dart --version`
- Default Flutter path: `/Users/heiwawa/fvm/default/bin/flutter`
- FVM default points to `/Users/heiwawa/fvm/versions/3.7.12`
- Working alternative: `/Users/heiwawa/fvm/versions/3.41.2/bin/flutter`

### Suggested Fix
Use `/Users/heiwawa/fvm/versions/3.41.2/bin/flutter` for this project, or repair ownership of `/Users/heiwawa/fvm/versions/3.7.12/bin/cache/dart-sdk` outside the project workflow.

### Metadata
- Reproducible: yes
- Related Files: none

---

## [ERR-20260429-002] android_build_environment_missing_java_sdk

**Logged**: 2026-04-29T17:43:00+08:00
**Priority**: high
**Status**: pending
**Area**: infra

### Summary
Android debug APK build could not be verified because the local Android build environment is incomplete.

### Error
```text
The operation couldn’t be completed. Unable to locate a Java Runtime.

Flutter requires Android SDK 36 and the Android BuildTools 28.0.3
```

### Context
- Command attempted: `/Users/heiwawa/fvm/versions/3.41.2/bin/flutter build apk --debug`
- Follow-up command: `android/gradlew --version`
- Flutter SDK used: `/Users/heiwawa/fvm/versions/3.41.2`
- `flutter doctor -v` reports Xcode is available, but Android toolchain is incomplete.

### Suggested Fix
Use Android Studio bundled JBR at `/Applications/Android Studio.app/Contents/jbr/Contents/Home`, then install Android SDK Platform 36, BuildTools 28.0.3, and repair/reinstall NDK 28.2.13676358 via sdkmanager.

### Metadata
- Reproducible: yes
- Related Files: android/

---
