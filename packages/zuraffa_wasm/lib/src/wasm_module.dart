import 'package:zuraffa_core/zuraffa_core.dart';

import 'wasm_port.dart';
import 'wasm_service.dart';

/// The `zuraffa_wasm` composition module: a [ZfaModule] that owns the wasm
/// capability and exposes the [WasmService] over a constructor-injected
/// [WasmPort].
///
/// It is a descriptor, not a service locator: the port (and through it the
/// platform adapter) is injected by the app composition, never resolved from
/// a global container.
class WasmModule implements ZfaModule {
  /// The injected capability port.
  final WasmPort port;

  WasmService? _service;

  WasmModule({this.port = const UnwiredWasmPort()});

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
    _service ??= WasmService(port: port);
    return const Ok<void, AppFailure>(null);
  }

  @override
  Future<void> stop() async {
    final service = _service;
    _service = null;
    if (service == null) return;
    final context = ZfaContext.root();
    for (final id in service.compiledModules.toList()) {
      try {
        await service.unload(id: id, context: context);
      } catch (_) {
        // Teardown is best-effort: a failing native unload must not abort it.
      }
    }
  }
}
