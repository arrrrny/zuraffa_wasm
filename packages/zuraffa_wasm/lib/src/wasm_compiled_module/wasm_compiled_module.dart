import 'package:zorphy_annotation/zorphy_annotation.dart';

part 'wasm_compiled_module.zorphy.dart';

/// A compiled WebAssembly module at the app-facing boundary: the module's
/// identity and the size of the image the platform compiled.
@ZorphyValue()
abstract class $WasmCompiledModule {
  String get id;
  int get byteLength;
}
