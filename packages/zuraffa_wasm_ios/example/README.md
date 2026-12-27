# zuraffa_wasm_ios Example

Offline, self-verifying example covering `IosWasmChannel`,
`mapIosWasmFailure`, and `IosWasmPort` (`REQ-07`).

```bash
cd packages/zuraffa_wasm_ios/example
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart run bin/zuraffa_wasm_ios_example.dart
```
