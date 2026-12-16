import 'dart:typed_data';

import 'package:zuraffa_core/zuraffa_core.dart';

import 'package:zuraffa_wasm_platform_interface/zuraffa_wasm_platform_interface.dart';

/// Facade over the [WasmPort]: owns the compiled-module registry
/// and turns lifecycle mistakes (double compile, call-before-compile)
/// into typed failures before they reach the platform.
class WasmService {
  final WasmPort port;
  final Map<String, CompiledWasmModule> _modules = {};

  WasmService({required this.port});

  /// The compiled modules currently held by this service.
  Set<String> get compiledModules => Set.unmodifiable(_modules.keys);

  Future<Result<bool, AppFailure>> supported(ZfaContext context) =>
      port.isSupported(context);

  Future<Result<CompiledWasmModule, AppFailure>> compile({
    required String id,
    required Uint8List bytes,
    required ZfaContext context,
  }) async {
    if (_modules.containsKey(id)) {
      return Err(
        AppFailure.conflict(
          message: 'Module "$id" is already compiled — unload it first.',
          code: 'already_compiled',
        ),
      );
    }
    final result = await port.compile(id: id, bytes: bytes, context: context);
    return result.map((module) {
      _modules[id] = module;
      return module;
    });
  }

  Future<Result<List<WasmValue>, AppFailure>> call({
    required String id,
    required String export,
    List<WasmValue> args = const [],
    required ZfaContext context,
  }) async {
    final failure = _requireCompiled(id);
    if (failure != null) return Err(failure);
    return port.invoke(id: id, export: export, args: args, context: context);
  }

  Future<Result<void, AppFailure>> unload({
    required String id,
    required ZfaContext context,
  }) async {
    final failure = _requireCompiled(id);
    if (failure != null) return Err(failure);
    final result = await port.unload(id: id, context: context);
    if (result.isOk) _modules.remove(id);
    return result;
  }

  AppFailure? _requireCompiled(String id) => _modules.containsKey(id)
      ? null
      : AppFailure.notFound(
          message: 'Module "$id" is not compiled — call compile() first.',
          code: 'not_compiled',
        );
}

/// A port placeholder used when no platform adapter was injected: every
/// operation surfaces the typed `port_not_wired` failure instead of a null
/// dereference at resolve time.
class UnwiredWasmPort implements WasmPort {
  const UnwiredWasmPort();

  static AppFailure _unwired() => AppFailure.unexpected(
    message:
        'No WasmPort was registered — wire the platform adapter '
        'for the running platform before resolving WasmService.',
    code: 'port_not_wired',
  );

  @override
  Future<Result<bool, AppFailure>> isSupported(ZfaContext context) async =>
      Err(_unwired());

  @override
  Future<Result<CompiledWasmModule, AppFailure>> compile({
    required String id,
    required Uint8List bytes,
    required ZfaContext context,
  }) async => Err(_unwired());

  @override
  Future<Result<List<WasmValue>, AppFailure>> invoke({
    required String id,
    required String export,
    List<WasmValue> args = const [],
    required ZfaContext context,
  }) async => Err(_unwired());

  @override
  Future<Result<void, AppFailure>> unload({
    required String id,
    required ZfaContext context,
  }) async => Err(_unwired());
}
