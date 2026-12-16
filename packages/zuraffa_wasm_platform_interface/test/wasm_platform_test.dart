// The platform contract: token-checked registration and the conformance
// checks every implementation must pass.
import 'package:test/test.dart';
import 'package:zuraffa_wasm_platform_interface/testing.dart';
import 'package:zuraffa_wasm_platform_interface/zuraffa_wasm_platform_interface.dart';

void main() {
  test('the fake passes the platform conformance checks', () async {
    await runZuraffaWasmPlatformConformance(FakeZuraffaWasmPlatform());
  });

  test('the isolate platform passes the platform conformance checks', () async {
    await runZuraffaWasmPlatformConformance(IsolateWasmPlatform());
  });

  test('a fake can replace the platform instance', () {
    final previous = ZuraffaWasmPlatform.instance;
    addTearDown(() => ZuraffaWasmPlatform.instance = previous);

    final fake = FakeZuraffaWasmPlatform();
    ZuraffaWasmPlatform.instance = fake;

    expect(ZuraffaWasmPlatform.instance, same(fake));
  });

  test('the instance setter rejects an implementation without the token', () {
    final previous = ZuraffaWasmPlatform.instance;
    addTearDown(() => ZuraffaWasmPlatform.instance = previous);

    expect(
      () => ZuraffaWasmPlatform.instance = _Impostor(),
      throwsA(isA<AssertionError>()),
    );
  });
}

/// Implements the contract without extending it, so it carries no token.
class _Impostor implements ZuraffaWasmPlatform {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
