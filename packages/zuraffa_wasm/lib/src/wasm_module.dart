import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm_platform_interface/zuraffa_wasm_platform_interface.dart';

import 'wasm_platform_selection.dart';
import 'wasm_service.dart';

/// The `zuraffa_wasm` composition module: a [ZfaModule] that owns the wasm
/// capability and exposes the [WasmService] over a constructor-injected
/// [WasmPort].
///
/// It is a descriptor, not a service locator: when a port is injected (tests,
/// app composition) that port is used; otherwise [start] registers the OS
/// adapter and falls back to [ZuraffaWasmPlatform.instance], never a global
/// container of its own.
class WasmModule extends ZfaModule {
  /// The injected capability port, or `null` to use the registered platform.
  final WasmPort? port;

  WasmService? _service;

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
    registerWasmPlatform();
    _service ??= WasmService(port: port ?? ZuraffaWasmPlatform.instance);
    return const Ok<void, AppFailure>(null);
  }

  @override
  Future<void> stop() async {
    final service = _service;
    _service = null;
    if (service != null) {
      final context = ZfaContext.root().withoutCancellation();
      for (final id in service.compiledModules.toList()) {
        try {
          await service.unload(id: id, context: context);
        } catch (_) {
          // Teardown is best-effort: a failing native unload must not abort it.
        }
      }
    }
    // Only the platform the module actually used is disposed; an injected
    // port does not own the shared platform slot.
    if (port == null) {
      await ZuraffaWasmPlatform.instance.dispose();
    }
  }
}
