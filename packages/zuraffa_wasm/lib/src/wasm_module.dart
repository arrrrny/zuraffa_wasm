import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm_platform_interface/zuraffa_wasm_platform_interface.dart';

import 'wasm_service.dart';

/// The `zuraffa_wasm` composition module: a [ZfaModule] that owns the wasm
/// capability and exposes the [WasmService] over a constructor-injected
/// [WasmPort].
///
/// It is a descriptor, not a service locator: when a port is injected (tests,
/// app composition) that port is used; otherwise [start] falls back to
/// [ZuraffaWasmPlatform.instance] (the isolate runtime unless the app
/// registered an OS adapter itself), never a global container of its own.
class WasmModule extends ZfaModule {
  /// The injected capability port, or `null` to use the registered platform.
  final WasmPort? port;

  WasmService? _service;

  /// The platform [start] bound the service to, owned by this module.
  ///
  /// Only set when [start] resolved the platform itself (no injected [port]);
  /// [stop] disposes exactly this instance, never whatever occupies the slot
  /// at teardown time.
  ZuraffaWasmPlatform? _startedPlatform;

  WasmModule({this.port});

  /// The service this module started, or `null` before [start].
  WasmService? get service => _service;

  @override
  String get id => 'zuraffa_wasm';

  @override
  Set<String> get dependsOn => const <String>{};

  @override
  void registerDescriptors(ZfaTypeRegistry registry) {}

  @override
  void configure(ZfaBootstrapBuilder builder) {}

  @override
  Future<Result<void, AppFailure>> start(ZfaContext context) async {
    final abort = context.abortFailure;
    if (abort != null) return Err(abort);
    if (_service == null) {
      final platform = port == null ? ZuraffaWasmPlatform.instance : null;
      _startedPlatform = platform;
      _service = WasmService(port: port ?? platform!);
    }
    return const Ok<void, AppFailure>(null);
  }

  @override
  Future<void> stop() async {
    final service = _service;
    _service = null;
    if (service != null) {
      final context = ZfaContext.root().withoutCancellation();
      final modules = service.compiledModules(context).valueOrNull;
      for (final id in (modules ?? const <String>{}).toList()) {
        try {
          await service.unload(id: id, context: context);
        } catch (_) {
          // Teardown is best-effort: a failing native unload must not abort it.
        }
      }
    }
    // Only the platform this module actually started on is released, and only
    // if it resolved one: an injected port does not own the shared slot, and a
    // later adapter registration is not this module's to tear down. When the
    // slot still holds it, resetting the registry disposes it and clears the
    // slot instead of leaving a disposed instance behind for the next start()
    // to bind; a newer registration is left untouched and only this module's
    // own port is disposed.
    final platform = _startedPlatform;
    _startedPlatform = null;
    if (platform != null) {
      if (identical(ZuraffaWasmPlatform.instance, platform)) {
        await ZuraffaWasmPlatform.resetForTesting();
      } else {
        await platform.dispose();
      }
    }
  }
}
