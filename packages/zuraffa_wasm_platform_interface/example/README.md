# zuraffa_wasm_platform_interface Example

Offline, self-verifying runnable example covering `REQ-03..REQ-05` (**22 / 22**
primary symbols on `zuraffa_wasm_platform_interface.dart` and **2 / 2** symbols
on `testing.dart`).

```bash
cd packages/zuraffa_wasm_platform_interface/example
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart run bin/zuraffa_wasm_platform_interface_example.dart
```
