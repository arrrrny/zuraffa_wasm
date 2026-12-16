/// A compiled WebAssembly module, bound to [id] inside the owning
/// engine/adapter until unloaded.
class CompiledWasmModule {
  final String id;
  final int byteLength;

  const CompiledWasmModule({required this.id, required this.byteLength});
}
