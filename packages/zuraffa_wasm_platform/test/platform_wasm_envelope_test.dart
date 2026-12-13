// Envelope contract tests.
import 'dart:async';

import 'package:test/test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm_platform/zuraffa_wasm_platform.dart';

void main() {
  final context = ZfaContext.root();

  group('PlatformWasmEnvelope', () {
    test('decodes success payloads', () async {
      final envelope = PlatformWasmEnvelope(
        invoke: (_, __) async => {'supported': true},
      );

      final result = await envelope.call('isSupported', const {}, context);

      expect(result.valueOrNull, {'supported': true});
    });

    test('native error payloads surface through the taxonomy', () async {
      final envelope = PlatformWasmEnvelope(
        invoke: (_, __) async => {
          'error': {'code': 'not_supported', 'message': 'no engine'},
        },
        mapNativeError: (code, message) =>
            AppFailure.unexpected(message: message, code: code),
      );

      final result = await envelope.call('isSupported', const {}, context);

      expect(result.errorOrNull?.code, 'not_supported');
      expect(result.errorOrNull, isA<UnexpectedFailure>());
    });

    test('unmapped native codes fall through to the core default', () async {
      final envelope = PlatformWasmEnvelope(
        invoke: (_, __) async => {
          'error': {'code': 'permission_denied', 'message': 'nope'},
        },
      );

      final result = await envelope.call('isSupported', const {}, context);

      expect(result.errorOrNull, isA<PolicyDeniedFailure>());
      expect(result.errorOrNull?.code, 'permission_denied');
    });

    test('a past-timeout call surfaces as the typed timeout', () async {
      final envelope = PlatformWasmEnvelope(
        invoke: (_, __) => Completer<Map<String, Object?>>().future,
        timeout: const Duration(milliseconds: 20),
      );

      final result = await envelope.call('isSupported', const {}, context);

      expect(result.errorOrNull, isA<TimeoutFailure>());
      expect(result.errorOrNull?.code, 'timeout');
      expect(result.errorOrNull?.isRetryable, isTrue);
    });

    test('non-map payloads surface as malformed_response', () async {
      final envelope = PlatformWasmEnvelope(invoke: (_, __) async => [1, 2, 3]);

      final result = await envelope.call('batch', const {}, context);

      expect(result.errorOrNull?.code, 'malformed_response');
    });

    test('typed failures thrown by the transport pass through', () async {
      const failure = NetworkFailure(
        message: 'connection reset',
        code: 'already_typed',
      );
      final envelope = PlatformWasmEnvelope(invoke: (_, __) => throw failure);

      final result = await envelope.call('isSupported', const {}, context);

      expect(result.errorOrNull, same(failure));
    });

    test('a cancelled context short-circuits the call', () async {
      final cancellation = CancellationToken();
      final cancelledContext = ZfaContext.root(cancellation: cancellation);
      cancellation.cancel();

      final envelope = PlatformWasmEnvelope(
        invoke: (_, __) async => {'supported': true},
      );

      final result = await envelope.call(
        'isSupported',
        const {},
        cancelledContext,
      );

      expect(result.errorOrNull, isA<CancelledFailure>());
    });
  });
}
