/// zuraffa_wasm — Wasm support for the Zuraffa ecosystem.
///
/// A pure-Dart port (`WasmPort`), a facade (`WasmService`), the
/// `WasmModule` composition unit, typed failures, and value codecs.
/// Platform adapters implement the port over an injected platform
/// channel — the shared envelope machinery lives in
/// `zuraffa_wasm_platform_interface`.
library;

export 'package:zuraffa_wasm_platform_interface/zuraffa_wasm_platform_interface.dart';

export 'src/wasm_call_config/wasm_call_config.dart';
export 'src/wasm_compiled_module/wasm_compiled_module.dart';
export 'src/wasm_module.dart';
export 'src/wasm_service.dart';
