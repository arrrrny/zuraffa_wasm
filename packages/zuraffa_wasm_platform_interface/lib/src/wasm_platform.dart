/// The federated platform contract of `zuraffa_wasm` (zuraffa_codegen#751).
///
/// Every implementation of the plugin extends [ZuraffaWasmPlatform] and
/// installs itself through [ZuraffaWasmPlatform.instance] in
/// `registerWith()`. The contract is the domain [WasmPort] plus a platform
/// identity token and a lifecycle: an app-facing module talks to one port,
/// whether that port is a native channel, an OS adapter, or the pure-Dart
/// isolate runtime that ships as the default.
library;

import 'dart:typed_data';

import 'package:zuraffa_core/zuraffa_core.dart';

import 'compiled_wasm_module.dart';
import 'wasm_isolate_runtime.dart';
import 'wasm_port.dart';
import 'wasm_value.dart';

/// The platform contract every `zuraffa_wasm` implementation extends.
///
/// [instance] is the one typed slot an implementation registers into: the
/// registry only accepts a [ZuraffaWasmPlatform], so an unrelated class
/// cannot impersonate a platform. The default instance is
/// [IsolateWasmPlatform], so the plugin executes real WASM on every host
/// before any native adapter registers.
abstract class ZuraffaWasmPlatform implements WasmPort, ZfaPlatformPort {
  /// Creates a platform implementation.
  ZuraffaWasmPlatform();

  /// The typed, test-resettable slot this contract is registered into
  /// (zuraffa_core#362): the registry owns the one implementation and its
  /// lifecycle, so no package hand-rolls a mutable global factory.
  static final ZfaPlatformPortRegistry<ZuraffaWasmPlatform> _platforms =
      ZfaPlatformPortRegistry<ZuraffaWasmPlatform>(IsolateWasmPlatform.new);

  /// The registered implementation: the isolate runtime unless an adapter
  /// registered over it.
  static ZuraffaWasmPlatform get instance => _platforms.port;

  /// Installs [value] as the platform implementation.
  static set instance(ZuraffaWasmPlatform value) => _platforms.register(value);

  /// Disposes the registered implementation and forgets it, so the next read
  /// starts from a fresh default instead of inheriting the previous state.
  static Future<void> resetForTesting() => _platforms.resetForTesting();

  /// Releases [port] through the registry.
  ///
  /// When the slot still holds [port] the registry is reset: [port] is
  /// disposed and forgotten, so the next read starts from the default. When a
  /// newer implementation has been registered since, only [port] itself is
  /// disposed and the newer registration is left untouched.
  static Future<void> release(ZuraffaWasmPlatform port) async {
    if (identical(_platforms.port, port)) {
      await _platforms.resetForTesting();
    } else {
      await port.dispose();
    }
  }

  /// Releases every resource this implementation holds.
  ///
  /// Idempotent, and it must not throw: the module's `stop()` and the
  /// conformance suite both call it more than once.
  @override
  Future<void> dispose();
}

/// The pure-Dart implementation: real WASM executed on a spawned isolate by
/// [WasmIsolateRuntime], with the ambient [ZfaContext] enforcing cancellation
/// and the deadline.
///
/// It is the default platform because it is the only implementation that
/// needs no native shell: Android/iOS/macOS adapters override it when the host
/// injects a channel.
class IsolateWasmPlatform extends ZuraffaWasmPlatform {
  /// Creates the isolate-backed platform.
  IsolateWasmPlatform({this.runtime = const WasmIsolateRuntime()});

  /// The isolate executor every call runs through.
  final WasmIsolateRuntime runtime;

  final Map<String, List<int>> _modules = {};

  /// The ids this platform holds executable images for.
  Iterable<String> get compiledModules => _modules.keys;

  @override
  Future<Result<bool, AppFailure>> isSupported(ZfaContext context) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    // The pure-Dart engine ships with the package: it is always available.
    return const Ok(true);
  }

  @override
  Future<Result<CompiledWasmModule, AppFailure>> compile({
    required String id,
    required Uint8List bytes,
    required ZfaContext context,
  }) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    _modules[id] = bytes;
    return Ok(CompiledWasmModule(id: id, byteLength: bytes.lengthInBytes));
  }

  @override
  Future<Result<List<WasmValue>, AppFailure>> invoke({
    required String id,
    required String export,
    List<WasmValue> args = const [],
    required ZfaContext context,
  }) {
    final abort = context.abortFailure;
    if (abort != null) return Future.value(Err(abort));
    final bytes = _modules[id];
    if (bytes == null) {
      return Future.value(
        Err(
          AppFailure.notFound(
            message: 'Module "$id" is not compiled on this platform.',
            code: 'not_compiled',
          ),
        ),
      );
    }
    return runtime.execute(
      WasmExecutionRequest(moduleBytes: bytes, export: export, args: args),
      context,
    );
  }

  @override
  Future<Result<void, AppFailure>> unload({
    required String id,
    required ZfaContext context,
  }) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    _modules.remove(id);
    return const Ok(null);
  }

  @override
  Future<void> dispose() async {
    _modules.clear();
  }
}
