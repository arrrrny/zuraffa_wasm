# zuraffa_wasm Example

Pub.dev-compliant, offline Flutter example for `zuraffa_wasm` covering
`REQ-01..REQ-02` (**5 / 5** primary symbols + **9** Zorphy companion surfaces)
and wiring sibling federated packages via local relative `path:` dependencies.

```bash
cd packages/zuraffa_wasm/example
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --concurrency=2 test/example_verification_test.dart
```
