// The composition module: platform selection, injected port precedence and
// teardown.
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm/zuraffa_wasm.dart';
import 'package:zuraffa_wasm_platform_interface/testing.dart';

/// A platform whose native unload throws for `bad`: teardown is best-effort
/// and must keep releasing the modules after it.
class _ThrowingUnloadPlatform extends FakeZuraffaWasmPlatform {
  final List<String> unloaded = [];

  @override
  Future<Result<void, AppFailure>> unload({
    required String id,
    required ZfaContext context,
  }) async {
    unloaded.add(id);
    if (id == 'bad') throw StateError('native unload failed');
    return super.unload(id: id, context: context);
  }
}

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

  test('stop keeps unloading after a failing native unload', () async {
    final port = _ThrowingUnloadPlatform();
    final module = WasmModule(port: port);
    await module.start(context);
    await module.service!.compile(
      id: 'bad',
      bytes: Uint8List(0),
      context: context,
    );
    await module.service!.compile(
      id: 'good',
      bytes: Uint8List(0),
      context: context,
    );

    await module.stop();

    expect(port.unloaded, ['bad', 'good']);
    expect(module.service, isNull);
  });

  test('stop before start leaves the platform slot alone', () async {
    final fake = FakeZuraffaWasmPlatform();
    final previous = ZuraffaWasmPlatform.instance;
    ZuraffaWasmPlatform.instance = fake;
    try {
      await WasmModule().stop();

      expect(fake.disposeCount, 0);
    } finally {
      ZuraffaWasmPlatform.instance = previous;
    }
  });

  test(
    'stop disposes the started platform, not a later registration',
    () async {
      final started = FakeZuraffaWasmPlatform();
      final later = FakeZuraffaWasmPlatform();
      final previous = ZuraffaWasmPlatform.instance;
      ZuraffaWasmPlatform.instance = started;
      try {
        final module = WasmModule();
        await module.start(context);
        ZuraffaWasmPlatform.instance = later;

        await module.stop();

        expect(started.disposeCount, 1);
        expect(later.disposeCount, 0);
      } finally {
        ZuraffaWasmPlatform.instance = previous;
      }
    },
  );
}
