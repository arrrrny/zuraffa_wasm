// App-package test harness.
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm/zuraffa_wasm.dart';

class _RecordingPort implements WasmPort {
  final List<String> calls = [];
  final List<List<WasmValue>> invokedArgs = [];

  @override
  Future<Result<bool, AppFailure>> isSupported(ZfaContext context) async {
    calls.add('isSupported');
    return const Ok(true);
  }

  @override
  Future<Result<CompiledWasmModule, AppFailure>> compile({
    required String id,
    required Uint8List bytes,
    required ZfaContext context,
  }) async {
    calls.add('compile:$id');
    return Ok(CompiledWasmModule(id: id, byteLength: bytes.lengthInBytes));
  }

  @override
  Future<Result<List<WasmValue>, AppFailure>> invoke({
    required String id,
    required String export,
    List<WasmValue> args = const [],
    required ZfaContext context,
  }) async {
    calls.add('invoke:$id:$export');
    invokedArgs.add(args);
    return const Ok([WasmI32(42)]);
  }

  @override
  Future<Result<void, AppFailure>> unload({
    required String id,
    required ZfaContext context,
  }) async {
    calls.add('unload:$id');
    return const Ok(null);
  }
}

void main() {
  final context = ZfaContext.root();

  group('WasmService', () {
    late _RecordingPort port;
    late WasmService service;

    setUp(() {
      port = _RecordingPort();
      service = WasmService(port: port);
    });

    test(
      'compile registers the module and call routes through the port',
      () async {
        final module = await service.compile(
          id: 'demo',
          bytes: Uint8List.fromList([1, 2, 3]),
          context: context,
        );

        expect(module.valueOrNull?.byteLength, 3);
        expect(service.compiledModules(context).valueOrNull, contains('demo'));

        final results = await service.call(
          config: WasmCallConfigValues.fromValues(
            moduleId: 'demo',
            export: 'run',
            args: const [WasmI32(1)],
          ),
          context: context,
        );

        expect(port.calls, contains('invoke:demo:run'));
        expect(port.invokedArgs.single.single, isA<WasmI32>());
        expect((port.invokedArgs.single.single as WasmI32).value, 1);
        expect(results.valueOrNull?.single, isA<WasmI32>());
        expect((results.valueOrNull!.single as WasmI32).value, 42);
      },
    );

    test(
      'call before compile surfaces the typed not_compiled failure',
      () async {
        final result = await service.call(
          config: WasmCallConfigValues.fromValues(
            moduleId: 'missing',
            export: 'run',
          ),
          context: context,
        );

        expect(result.errorOrNull, isA<NotFoundFailure>());
        expect(result.errorOrNull?.code, 'not_compiled');
      },
    );

    test('double compile surfaces already_compiled', () async {
      await service.compile(id: 'demo', bytes: Uint8List(0), context: context);

      final result = await service.compile(
        id: 'demo',
        bytes: Uint8List(0),
        context: context,
      );

      expect(result.errorOrNull, isA<ConflictFailure>());
      expect(result.errorOrNull?.code, 'already_compiled');
    });

    test('unload releases the module and further calls fail typed', () async {
      await service.compile(id: 'demo', bytes: Uint8List(0), context: context);
      final unloaded = await service.unload(id: 'demo', context: context);

      expect(unloaded.isOk, isTrue);
      expect(
        service.compiledModules(context).valueOrNull,
        isNot(contains('demo')),
      );
      final result = await service.call(
        config: WasmCallConfigValues.fromValues(
          moduleId: 'demo',
          export: 'run',
        ),
        context: context,
      );
      expect(result.errorOrNull?.code, 'not_compiled');
    });

    test('compiledModules surfaces the context abort failure', () {
      final cancellation = CancellationToken();
      cancellation.cancel();

      final result = service.compiledModules(
        ZfaContext.root(cancellation: cancellation),
      );

      expect(result.errorOrNull, isA<CancelledFailure>());
    });

    test('an unwired port surfaces typed port_not_wired', () async {
      final service = WasmService(port: const UnwiredWasmPort());

      final result = await service.supported(context);

      expect(result.errorOrNull, isA<UnexpectedFailure>());
      expect(result.errorOrNull?.code, 'port_not_wired');
    });

    test('a wired port binds the service to it', () async {
      expect(
        (await WasmService(port: _RecordingPort()).supported(context))
            .valueOrNull,
        isTrue,
      );
    });
  });

  group('WasmModule', () {
    test('is a ZfaModule with a stable identity', () {
      final module = WasmModule(port: _RecordingPort());

      expect(module.id, 'zuraffa_wasm');
      expect(module.dependsOn, isEmpty);
      expect(module.service, isNull);
    });

    test('start exposes the service over the injected port', () async {
      final module = WasmModule(port: _RecordingPort());

      final started = await module.start(context);

      expect(started.isOk, isTrue);
      expect(module.service, isNotNull);
      expect((await module.service!.supported(context)).valueOrNull, isTrue);
    });

    test('start is idempotent and stop is idempotent', () async {
      final module = WasmModule(port: _RecordingPort());
      await module.start(context);
      final service = module.service;

      await module.start(context);
      expect(module.service, same(service));

      await module.stop();
      await module.stop();
      expect(module.service, isNull);
    });

    test('start returns the context abort failure without wiring', () async {
      final cancellation = CancellationToken();
      cancellation.cancel();
      final module = WasmModule(port: _RecordingPort());

      final started = await module.start(
        ZfaContext.root(cancellation: cancellation),
      );

      expect(started.errorOrNull, isA<CancelledFailure>());
      expect(module.service, isNull);
    });

    test('descriptor hooks are empty no-ops', () {
      final module = WasmModule(port: _RecordingPort());

      module.registerDescriptors(ZfaTypeRegistry());
      module.configure(ZfaBootstrapBuilder());

      expect(module.service, isNull);
    });

    test(
      'stop unloads every compiled module before dropping the service',
      () async {
        final port = _RecordingPort();
        final module = WasmModule(port: port);
        await module.start(context);
        await module.service!.compile(
          id: 'demo',
          bytes: Uint8List(0),
          context: context,
        );

        await module.stop();

        expect(port.calls, contains('unload:demo'));
        expect(module.service, isNull);
      },
    );
  });

  group('WasmValue', () {
    test('round-trips through the channel encoding', () {
      final i32 = WasmValue.decode(WasmI32(7).encode());
      expect(i32, isA<WasmI32>());

      final i64 = WasmValue.decode(
        WasmI64(BigInt.parse('9007199254740993')).encode(),
      );
      expect((i64 as WasmI64).value, BigInt.parse('9007199254740993'));

      final f64 = WasmValue.decode(WasmF64(1.5).encode());
      expect((f64 as WasmF64).value, 1.5);
    });

    test('rejects payloads it cannot decode', () {
      expect(
        () => WasmValue.decode(const [1, 2, 3]),
        throwsA(
          isA<WasmException>().having((e) => e.code, 'code', 'malformed_value'),
        ),
      );
    });
  });
}
