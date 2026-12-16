// IsolateComputePool: real off-main-isolate execution over the kernel's
// ZfaComputePool seam, with kill-based cancellation.
import 'dart:isolate';

import 'package:test/test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm_platform_interface/zuraffa_wasm_platform_interface.dart';

int _addOne(int value) => value + 1;

String _whereAmI(Object? _) => Isolate.current.debugName ?? 'unnamed';

void _spinForever(Object? _) {
  while (true) {
    // The VM interrupts this at loop back edges when the isolate is killed.
  }
}

void _boom(Object? _) => throw StateError('boom');

void main() {
  const pool = IsolateComputePool();

  test('runs the work and answers its value', () async {
    final result = await pool.run<int, int>(41, _addOne);

    expect(result.valueOrNull, 42);
  });

  test('runs the work on a spawned isolate', () async {
    final result = await pool.run<Object?, String>(null, _whereAmI);

    expect(result.valueOrNull, 'zfa_compute_pool');
  });

  test('a thrown work error becomes a typed failure', () async {
    final result = await pool.run<Object?, void>(null, _boom);

    expect(result.errorOrNull?.code, 'isolate_work_error');
  });

  test('a cancelled context kills the running isolate', () async {
    final cancellation = CancellationToken();
    final context = ZfaContext.root(cancellation: cancellation);
    final pending = pool.run<Object?, void>(
      null,
      _spinForever,
      context: context,
    );

    await Future<void>.delayed(const Duration(milliseconds: 20));
    cancellation.cancel('operator cancelled');

    final result = await pending.timeout(const Duration(seconds: 5));
    expect(result.errorOrNull, isA<CancelledFailure>());
  });

  test('an elapsed deadline kills the running isolate', () async {
    final context = ZfaContext.root(
      deadline: DateTime.now().add(const Duration(milliseconds: 50)),
    );

    final result = await pool
        .run<Object?, void>(null, _spinForever, context: context)
        .timeout(const Duration(seconds: 5));

    expect(result.errorOrNull, isA<TimeoutFailure>());
  });

  test('a done context never spawns', () async {
    final cancellation = CancellationToken()..cancel();
    final result = await pool.run<int, int>(
      41,
      _addOne,
      context: ZfaContext.root(cancellation: cancellation),
    );

    expect(result.errorOrNull, isA<CancelledFailure>());
  });
}
