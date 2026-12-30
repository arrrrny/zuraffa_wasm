# Workaround: `federated-plugin-metadata`

- **Issue**: https://github.com/arrrrny/zuraffa_wasm/issues/32
- **Source**: `EXAMPLE_PLAN.md` (`REQ-02`)
- **Discovered at**: `zuraffa_wasm@8.0.0-dev.66` (`002c89d`)

## Why (Misfire + Root Cause)

`packages/zuraffa_wasm/pubspec.yaml` declares `default_package` endorsements for `zuraffa_wasm_android`, `zuraffa_wasm_ios`, and `zuraffa_wasm_macos`, while those three pure-Dart sibling packages omit `flutter.plugin.platforms` metadata. Running `flutter test` in `packages/zuraffa_wasm/example` emits three missing-default-plugin warnings.

## What (Isolated Workaround)

- File: `packages/zuraffa_wasm/example/test/example_verification_test.dart`
  - Documented the three expected plugin-resolver warnings inline and kept all assertions green offline via `FakeZuraffaWasmPlatform` and direct `dart run` checks in each sibling package.
  - No package `pubspec.yaml` or `lib/` files were modified.

## Proper Implementation Plan

1. Add matching `flutter.plugin.platforms` metadata to `zuraffa_wasm_android`, `zuraffa_wasm_ios`, and `zuraffa_wasm_macos`, or remove the unbacked `default_package` endorsements from `packages/zuraffa_wasm/pubspec.yaml`.

## Exit Criteria

- `arrrrny/zuraffa_wasm#32` is resolved and `flutter test --concurrency=2` in `packages/zuraffa_wasm/example` prints zero missing-default-plugin warnings.
