import 'package:zorphy_annotation/zorphy_annotation.dart';
import 'package:zuraffa_wasm_platform_interface/zuraffa_wasm_platform_interface.dart';

part 'wasm_call_config.zorphy.dart';

/// One call into a compiled module at the app-facing boundary: which module,
/// which export, and the arguments in their transport encoding.
///
/// [args] holds `WasmValue.encode()` values, never live [WasmValue] objects:
/// the generated `toWire`/`fromWire` copy them verbatim, so a live object
/// would make `toJson()` throw and `fromWire` reject the payload. Decode them
/// with [WasmValue.decode] (or [WasmCallConfigValues.values]) before invoking.
@ZorphyValue()
abstract class $WasmCallConfig {
  String get moduleId;
  String get export;
  List<Object?> get args;
}

/// Typed conveniences over the wire-safe [WasmCallConfig].
extension WasmCallConfigValues on WasmCallConfig {
  /// Builds a config from typed values, encoding each for transport.
  static WasmCallConfig fromValues({
    required String moduleId,
    required String export,
    List<WasmValue> args = const [],
  }) => WasmCallConfig.fromTrusted(
    moduleId: moduleId,
    export: export,
    args: [for (final value in args) value.encode()],
  );

  /// The typed arguments, decoded from their transport encoding.
  List<WasmValue> get values => [for (final arg in args) WasmValue.decode(arg)];
}
