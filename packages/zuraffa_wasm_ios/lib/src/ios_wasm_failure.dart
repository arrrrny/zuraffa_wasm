import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm_platform/zuraffa_wasm_platform.dart';

/// The iOS taxonomy: delegates to the shared
/// [defaultWasmFailure] mapping so the federated adapters cannot drift
/// apart. Unknown codes are preserved verbatim as
/// [AppFailure.unexpected] rather than dropped.
AppFailure mapIosWasmFailure(String code, String message) =>
    defaultWasmFailure(code, message);
