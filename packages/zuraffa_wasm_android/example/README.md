# zuraffa_wasm_android Example

Offline, self-verifying example covering `AndroidWasmChannel`,
`mapAndroidWasmFailure`, and `AndroidWasmPort` (`REQ-06`).

```bash
cd packages/zuraffa_wasm_android/example
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart run bin/zuraffa_wasm_android_example.dart
```
