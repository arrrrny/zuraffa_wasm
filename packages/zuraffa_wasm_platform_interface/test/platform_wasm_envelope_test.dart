// Envelope contract tests.
import 'dart:async';

import 'package:test/test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm_platform_interface/zuraffa_wasm_platform_interface.dart';

void main() {
  final context = ZfaContext.root();

  group('PlatformWasmEnvelope', () {
    test('decodes success payloads', () async {
      final envelope = PlatformWasmEnvelope(
        invoke: (_, _) async => {'supported': true},
      );

      final result = await envelope.call('isSupported', const {}, context);

      expect(result.valueOrNull, {'supported': true});
    });

    test('native error payloads surface through the taxonomy', () async {
      final envelope = PlatformWasmEnvelope(
        invoke: (_, _) async => {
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
        invoke: (_, _) async => {
          'error': {'code': 'permission_denied', 'message': 'nope'},
        },
      );

      final result = await envelope.call('isSupported', const {}, context);

      expect(result.errorOrNull, isA<PolicyDeniedFailure>());
      expect(result.errorOrNull?.code, 'permission_denied');
    });

    test('a past-timeout call surfaces as the typed timeout', () async {
      final envelope = PlatformWasmEnvelope(
        invoke: (_, _) => Completer<Map<String, Object?>>().future,
        timeout: const Duration(milliseconds: 20),
      );

      final result = await envelope.call('isSupported', const {}, context);

      expect(result.errorOrNull, isA<TimeoutFailure>());
      expect(result.errorOrNull?.code, 'timeout');
      expect(result.errorOrNull?.isRetryable, isTrue);
    });

    test('non-map payloads surface as malformed_response', () async {
      final envelope = PlatformWasmEnvelope(invoke: (_, _) async => [1, 2, 3]);

      final result = await envelope.call('batch', const {}, context);

      expect(result.errorOrNull?.code, 'malformed_response');
      expect(
        result.errorOrNull?.message,
        'The platform call "batch" returned a non-map payload: [1, 2, 3]',
      );
    });

    for (final window in const [Duration.zero, Duration(milliseconds: -1)]) {
      test(
        'a non-positive window ($window) times out before invoking',
        () async {
          var invoked = false;
          final envelope = PlatformWasmEnvelope(
            invoke: (_, _) {
              invoked = true;
              return Completer<Map<String, Object?>>().future;
            },
            timeout: window,
          );

          final result = await envelope.call('isSupported', const {}, context);

          expect(result.errorOrNull, isA<TimeoutFailure>());
          expect(result.errorOrNull?.message, contains('timeout window'));
          expect(invoked, isFalse);
        },
      );
    }

    test(
      'a deadline exactly on the window boundary is deadline-bound',
      () async {
        final now = DateTime.utc(2026, 1, 1);
        final context = ZfaContext.root(
          deadline: now.add(const Duration(milliseconds: 20)),
          clock: _FixedClock(now),
        );
        final envelope = PlatformWasmEnvelope(
          invoke: (_, _) => Completer<Map<String, Object?>>().future,
          timeout: const Duration(milliseconds: 20),
        );

        final result = await envelope.call('isSupported', const {}, context);

        expect(result.errorOrNull, isA<TimeoutFailure>());
        expect(
          result.errorOrNull?.message,
          'The platform call "isSupported" was aborted: the context deadline elapsed.',
        );
      },
    );

    test('typed failures thrown by the transport pass through', () async {
      const failure = NetworkFailure(
        message: 'connection reset',
        code: 'already_typed',
      );
      final envelope = PlatformWasmEnvelope(invoke: (_, _) => throw failure);

      final result = await envelope.call('isSupported', const {}, context);

      expect(result.errorOrNull, same(failure));
    });

    test('a cancelled context short-circuits the call', () async {
      final cancellation = CancellationToken();
      final cancelledContext = ZfaContext.root(cancellation: cancellation);
      cancellation.cancel();

      final envelope = PlatformWasmEnvelope(
        invoke: (_, _) async => {'supported': true},
      );

      final result = await envelope.call(
        'isSupported',
        const {},
        cancelledContext,
      );

      expect(result.errorOrNull, isA<CancelledFailure>());
    });

    test('a context cancelled mid-flight aborts the call', () async {
      final cancellation = CancellationToken();
      final context = ZfaContext.root(cancellation: cancellation);
      final started = Completer<void>();
      final envelope = PlatformWasmEnvelope(
        invoke: (_, _) {
          if (!started.isCompleted) started.complete();
          return Completer<Map<String, Object?>>().future;
        },
        timeout: const Duration(seconds: 5),
      );

      final pending = envelope.call('isSupported', const {}, context);
      await started.future;
      cancellation.cancel('operator cancelled');

      final result = await pending;

      expect(result.errorOrNull, isA<CancelledFailure>());
    });

    test('an elapsed context deadline aborts the call mid-flight', () async {
      final context = ZfaContext.root(
        deadline: DateTime.now().add(const Duration(milliseconds: 50)),
      );
      final stopwatch = Stopwatch()..start();
      final envelope = PlatformWasmEnvelope(
        invoke: (_, _) => Completer<Map<String, Object?>>().future,
        timeout: const Duration(seconds: 5),
      );

      final result = await envelope.call('isSupported', const {}, context);
      stopwatch.stop();

      expect(result.errorOrNull, isA<TimeoutFailure>());
      expect(result.errorOrNull?.message, contains('deadline'));
      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 4)));
    });
  });

  group('defaultWasmFailure', () {
    test('maps both cancellation codes to a cancelled failure', () {
      expect(defaultWasmFailure('cancelled', 'stop'), isA<CancelledFailure>());
      expect(
        defaultWasmFailure('user_cancelled', 'stop'),
        isA<CancelledFailure>(),
      );
    });

    test('maps both network codes to an unknown-reason network failure', () {
      for (final code in ['network', 'network_error']) {
        final failure = defaultWasmFailure(code, 'offline');
        expect(failure, isA<NetworkFailure>(), reason: code);
        expect(
          (failure as NetworkFailure).reason,
          NetworkFailureReason.unknown,
          reason: code,
        );
        expect(failure.code, code);
      }
    });
  });
}

/// A clock pinned to one instant, so deadline arithmetic is exact.
class _FixedClock implements ZfaClock {
  const _FixedClock(this.instant);

  final DateTime instant;

  @override
  DateTime get now => instant;

  @override
  int get nowMillis => instant.millisecondsSinceEpoch;

  @override
  Future<void> sleep(Duration by) => Future<void>.delayed(by);

  @override
  Timer createTimer(Duration by, void Function() callback) =>
      Timer(by, callback);
}
