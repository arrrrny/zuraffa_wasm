// Adapter test harness over a fake injected channel
// (success, taxonomy, timeout, transport error, cancellation).
import 'dart:async';

import 'package:test/test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm_platform_interface/zuraffa_wasm_platform_interface.dart';
import 'package:zuraffa_wasm_android/zuraffa_wasm_android.dart';

void main() {
  final context = ZfaContext.root();

  group('AndroidWasmAdapter', () {
    test('isSupported decodes the native payload', () async {
      final channel = AndroidWasmChannel(
        invoke: (_, _) async => {'supported': true},
      );
      final port = AndroidWasmPort(channel: channel);

      expect((await port.isSupported(context)).valueOrNull, isTrue);
    });

    test('invoke success decodes values through the envelope', () async {
      final channel = AndroidWasmChannel(
        invoke: (method, args) async => {
          'values': [42],
        },
      );
      final port = AndroidWasmPort(channel: channel);

      final values = await port.invoke(
        id: 'demo',
        export: 'run',
        args: const [WasmI32(1)],
        context: context,
      );

      expect(values.valueOrNull?.single, isA<WasmI32>());
    });

    test('a malformed i64 payload surfaces as a typed failure', () async {
      final channel = AndroidWasmChannel(
        invoke: (_, _) async => {
          'values': ['abc'],
        },
      );
      final port = AndroidWasmPort(channel: channel);

      final result = await port.invoke(
        id: 'demo',
        export: 'run',
        context: context,
      );

      expect(result.errorOrNull, isA<UnexpectedFailure>());
      expect(result.errorOrNull?.code, 'malformed_value');
    });

    test('native error payloads surface as typed failures', () async {
      final channel = AndroidWasmChannel(
        invoke: (_, _) async => {
          'error': {'code': 'not_supported', 'message': 'no wasm engine'},
        },
      );

      final result = await channel.call('isSupported', const {}, context);

      expect(result.errorOrNull, isA<UnexpectedFailure>());
      expect(result.errorOrNull?.code, 'not_supported');
    });

    test('timeout surfaces as the typed timeout', () async {
      final channel = AndroidWasmChannel(
        invoke: (_, _) => Completer<Map<String, Object?>>().future,
        timeout: const Duration(milliseconds: 20),
      );

      final result = await channel.call('isSupported', const {}, context);

      expect(result.errorOrNull, isA<TimeoutFailure>());
    });

    test('a transport error surfaces as a typed channel failure', () async {
      final channel = AndroidWasmChannel(
        invoke: (_, _) => throw StateError('boom'),
      );

      final result = await channel.call('isSupported', const {}, context);

      expect(result.errorOrNull, isA<UnexpectedFailure>());
      expect(result.errorOrNull?.code, 'channel_error');
    });

    test('a cancelled context short-circuits the call', () async {
      final cancellation = CancellationToken();
      cancellation.cancel();
      final cancelled = ZfaContext.root(cancellation: cancellation);
      final channel = AndroidWasmChannel(
        invoke: (_, _) async => {'supported': true},
      );

      final result = await channel.call('isSupported', const {}, cancelled);

      expect(result.errorOrNull, isA<CancelledFailure>());
    });

    test('registerWith installs the adapter only when a channel is bound', () {
      final previous = ZuraffaWasmPlatform.instance;
      addTearDown(() => ZuraffaWasmPlatform.instance = previous);

      AndroidWasmPort.registerWith();
      expect(ZuraffaWasmPlatform.instance, isA<IsolateWasmPlatform>());

      AndroidWasmPort.registerWith(
        channel: AndroidWasmChannel(
          invoke: (_, _) async => {'supported': true},
        ),
      );
      expect(ZuraffaWasmPlatform.instance, isA<AndroidWasmPort>());
    });
  });
}
