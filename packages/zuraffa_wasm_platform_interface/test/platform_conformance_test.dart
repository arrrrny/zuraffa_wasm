// The shared platform conformance suite (zuraffa_core#362): registration,
// cancellation, the error taxonomy and teardown are pinned once in the kernel,
// and this subject supplies only the wasm-specific wiring.
import 'dart:typed_data';

import 'package:test/test.dart';
import 'package:zuraffa_core/testing.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm_platform_interface/zuraffa_wasm_platform_interface.dart';

/// A module startable in isolation: the suite needs one teardown to prove.
final class _PlatformModule extends ZfaModule {
  @override
  String get id => 'zuraffa_wasm_platform_lifecycle';

  @override
  Future<Result<void, AppFailure>> start(ZfaContext context) async {
    ZuraffaWasmPlatform.instance;
    return const Ok<void, AppFailure>(null);
  }

  @override
  Future<void> stop() => ZuraffaWasmPlatform.resetForTesting();
}

/// Drives the wasm platform contract through the kernel suite.
final class _WasmPlatformSubject implements ZfaPlatformConformanceSubject {
  /// One module instance, so the suite's start and repeated stops hit the
  /// same object: a fresh instance per access would make the teardown check
  /// vacuous.
  final _PlatformModule _module = _PlatformModule();

  @override
  String get name => 'zuraffa_wasm';

  @override
  ZfaModule get module => _module;

  @override
  ZfaContext liveContext() => ZfaContext.root();

  @override
  ZfaContext cancelledContext() {
    final token = CancellationToken()..cancel('conformance');
    return ZfaContext.root(cancellation: token);
  }

  @override
  Future<Result<Object?, AppFailure>> invoke(ZfaContext context) async {
    final result = await ZuraffaWasmPlatform.instance.compile(
      id: 'conformance',
      bytes: Uint8List(0),
      context: context,
    );
    return result.map<Object?>((module) => module);
  }

  @override
  Map<Object, String> get platformErrors => <Object, String>{
    StateError('native'): zfaPlatformNativeErrorCode,
  };

  @override
  ZfaPlatformPort? registerWith() {
    ZuraffaWasmPlatform.instance = IsolateWasmPlatform();
    return ZuraffaWasmPlatform.instance;
  }

  @override
  int get liveResourceCount => 0;
}

void main() {
  tearDown(() => ZuraffaWasmPlatform.resetForTesting());

  const harness = ZfaConformanceHarness(
    group: group,
    test: test,
    expectEqual: expect,
    fail: fail,
    addTearDown: addTearDown,
  );

  ZfaPlatformConformanceSuite(
    harness: harness,
    subject: _WasmPlatformSubject(),
  ).run();
}
