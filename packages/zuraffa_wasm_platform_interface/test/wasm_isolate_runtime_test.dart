// WasmIsolateRuntime contract: real WASM executes on a spawned isolate, a
// trap stays typed, and a mid-flight cancel or an elapsed deadline kills the
// running isolate instead of waiting for it.
import 'dart:async';
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm_platform_interface/zuraffa_wasm_platform_interface.dart';

import 'support/wasm_builder.dart';

void main() {
  const runtime = WasmIsolateRuntime();

  Uint8List moduleOf(List<WasmFunction> functions) {
    final builder = WasmModuleBuilder();
    for (final function in functions) {
      builder.addFunction(function);
    }
    return builder.build();
  }

  Uint8List addModule() => moduleOf([
    WasmFunction(
      export: 'add',
      params: [WasmType.i32, WasmType.i32],
      results: [WasmType.i32],
      // local.get 0; local.get 1; i32.add
      body: [0x20, 0x00, 0x20, 0x01, 0x6A],
    ),
  ]);

  Uint8List i64MulModule() => moduleOf([
    WasmFunction(
      export: 'mul64',
      params: [WasmType.i64, WasmType.i64],
      results: [WasmType.i64],
      // local.get 0; local.get 1; i64.mul
      body: [0x20, 0x00, 0x20, 0x01, 0x7E],
    ),
  ]);

  Uint8List f64AddModule() => moduleOf([
    WasmFunction(
      export: 'addf',
      params: [WasmType.f64, WasmType.f64],
      results: [WasmType.f64],
      // local.get 0; local.get 1; f64.add
      body: [0x20, 0x00, 0x20, 0x01, 0xA0],
    ),
  ]);

  Uint8List callModule() => moduleOf([
    WasmFunction(
      params: [WasmType.i32],
      results: [WasmType.i32],
      // local.get 0; i32.const 1; i32.add
      body: [0x20, 0x00, 0x41, 0x01, 0x6A],
    ),
    WasmFunction(
      export: 'increment',
      params: [WasmType.i32],
      results: [WasmType.i32],
      // local.get 0; call 0
      body: [0x20, 0x00, 0x10, 0x00],
    ),
  ]);

  Uint8List trapModule() => moduleOf([
    WasmFunction(
      export: 'boom',
      params: const [],
      results: const [],
      body: [0x00], // unreachable
    ),
  ]);

  Uint8List i32RemModule() => moduleOf([
    WasmFunction(
      export: 'rem',
      params: [WasmType.i32, WasmType.i32],
      results: [WasmType.i32],
      // local.get 0; local.get 1; i32.rem_s
      body: [0x20, 0x00, 0x20, 0x01, 0x6F],
    ),
  ]);

  Uint8List badLocalModule() => moduleOf([
    WasmFunction(
      export: 'bad',
      params: const [],
      results: const [],
      // local.get 3 with no params and no declared locals; drop
      body: [0x20, 0x03, 0x1A],
    ),
  ]);

  Uint8List spinForeverModule() => moduleOf([
    WasmFunction(
      export: 'spin',
      params: const [],
      results: const [],
      // loop; br 0; end
      body: [0x03, 0x40, 0x0C, 0x00, 0x0B],
    ),
  ]);

  Future<Result<List<WasmValue>, AppFailure>> execute(
    Uint8List bytes,
    String export, {
    List<WasmValue> args = const [],
    ZfaContext? context,
  }) => runtime.execute(
    WasmExecutionRequest(moduleBytes: bytes, export: export, args: args),
    context ?? ZfaContext.root(),
  );

  group('WasmIsolateRuntime', () {
    test('executes a real i32 export', () async {
      final result = await execute(
        addModule(),
        'add',
        args: const [WasmI32(2), WasmI32(40)],
      );

      expect(result.isOk, isTrue, reason: '${result.errorOrNull}');
      expect(result.valueOrNull?.single, isA<WasmI32>());
      expect((result.valueOrNull!.single as WasmI32).value, 42);
    });

    test('executes i64 and f64 exports', () async {
      final i64 = await execute(
        i64MulModule(),
        'mul64',
        args: [WasmI64(BigInt.from(6)), WasmI64(BigInt.from(7))],
      );
      expect((i64.valueOrNull!.single as WasmI64).value, BigInt.from(42));

      final f64 = await execute(
        f64AddModule(),
        'addf',
        args: const [WasmF64(0.5), WasmF64(41.5)],
      );
      expect((f64.valueOrNull!.single as WasmF64).value, 42.0);
    });

    test('calls another function of the module', () async {
      final result = await execute(
        callModule(),
        'increment',
        args: const [WasmI32(41)],
      );

      expect((result.valueOrNull!.single as WasmI32).value, 42);
    });

    test('a trap surfaces as a typed wasm_trap failure', () async {
      final result = await execute(trapModule(), 'boom');

      expect(result.errorOrNull, isA<UnexpectedFailure>());
      expect(result.errorOrNull?.code, 'wasm_trap');
    });

    test('i32.rem_s keeps the sign of the dividend', () async {
      final negativeDividend = await execute(
        i32RemModule(),
        'rem',
        args: const [WasmI32(-5), WasmI32(3)],
      );
      expect((negativeDividend.valueOrNull!.single as WasmI32).value, -2);

      final negativeDivisor = await execute(
        i32RemModule(),
        'rem',
        args: const [WasmI32(5), WasmI32(-3)],
      );
      expect((negativeDivisor.valueOrNull!.single as WasmI32).value, 2);
    });

    test('an out-of-range local index is a typed module failure', () async {
      final result = await execute(badLocalModule(), 'bad');

      expect(result.errorOrNull?.code, 'wasm_invalid_module');
    });

    test('an unknown export surfaces as a typed failure', () async {
      final result = await execute(addModule(), 'missing');

      expect(result.errorOrNull?.code, 'wasm_export_not_found');
    });

    test('a malformed module surfaces as a typed failure', () async {
      final result = await execute(
        Uint8List.fromList([0x00, 0x61, 0x73, 0x6D, 0x01, 0x00]),
        'add',
      );

      expect(result.errorOrNull?.code, 'wasm_invalid_module');
    });

    test('runs WASM off the main isolate without blocking it', () async {
      final cancellation = CancellationToken();
      final context = ZfaContext.root(cancellation: cancellation);
      final pending = execute(spinForeverModule(), 'spin', context: context);

      var ticked = false;
      Timer(const Duration(milliseconds: 5), () => ticked = true);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(
        ticked,
        isTrue,
        reason: 'the main isolate kept serving timers while WASM ran',
      );

      cancellation.cancel();
      await pending;
    });

    test('a mid-flight cancellation kills the running isolate', () async {
      final cancellation = CancellationToken();
      final context = ZfaContext.root(cancellation: cancellation);
      final stopwatch = Stopwatch()..start();

      final pending = execute(spinForeverModule(), 'spin', context: context);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      cancellation.cancel('operator cancelled');

      final result = await pending.timeout(const Duration(seconds: 5));
      stopwatch.stop();

      expect(result.errorOrNull, isA<CancelledFailure>());
      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 5)));
    });

    test('an elapsed deadline kills the running isolate', () async {
      final context = ZfaContext.root(
        deadline: DateTime.now().add(const Duration(milliseconds: 50)),
      );
      final stopwatch = Stopwatch()..start();

      final result = await execute(
        spinForeverModule(),
        'spin',
        context: context,
      ).timeout(const Duration(seconds: 5));
      stopwatch.stop();

      expect(result.errorOrNull, isA<TimeoutFailure>());
      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 5)));
    });
  });
}
