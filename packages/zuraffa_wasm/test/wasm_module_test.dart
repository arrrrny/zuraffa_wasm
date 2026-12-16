// The composition module: platform selection, injected port precedence and
// teardown.
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm/zuraffa_wasm.dart';
import 'package:zuraffa_wasm_platform_interface/testing.dart';

void main() {
  final context = ZfaContext.root();

  test(
    'start falls back to the isolate platform when no adapter exists',
    () async {
      final module = WasmModule();

      final started = await module.start(context);

      expect(started.isOk, isTrue);
      expect(
        await module.service!.supported(context),
        isA<Ok<bool, AppFailure>>(),
      );
      await module.stop();
    },
  );

  test('an injected port wins over the platform slot', () async {
    final fake = FakeZuraffaWasmPlatform();
    final module = WasmModule(port: fake);

    await module.start(context);
    await module.service!.supported(context);

    expect(fake.invocations, contains('isSupported'));
    await module.stop();
  });

  test('stop unloads every compiled module', () async {
    final fake = FakeZuraffaWasmPlatform();
    final module = WasmModule(port: fake);
    await module.start(context);
    await module.service!.compile(
      id: 'demo',
      bytes: Uint8List(0),
      context: context,
    );

    await module.stop();

    expect(fake.invocations, contains('unload:demo'));
    expect(module.service, isNull);
  });
}
