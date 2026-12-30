# zuraffa_wasm_macos Example

Offline, self-verifying example covering `MacosWasmChannel`,
`mapMacosWasmFailure`, and `MacosWasmPort` (`REQ-08`).

```bash
cd packages/zuraffa_wasm_macos/example
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart run bin/zuraffa_wasm_macos_example.dart
```
