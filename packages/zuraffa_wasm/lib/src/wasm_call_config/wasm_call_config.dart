import 'package:zorphy_annotation/zorphy_annotation.dart';
import 'package:zuraffa_wasm_platform_interface/zuraffa_wasm_platform_interface.dart';

part 'wasm_call_config.zorphy.dart';

/// One call into a compiled module at the app-facing boundary: which module,
/// which export, and the typed arguments.
@ZorphyValue()
abstract class $WasmCallConfig {
  String get moduleId;
  String get export;
  List<WasmValue> get args;
}
