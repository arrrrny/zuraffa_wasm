import 'package:test/test.dart';
import 'package:zuraffa_wasm/zuraffa_wasm.dart';

void main() {
  group('WasmCompiledModule', () {
    test('has value semantics and a copyWith', () {
      final module = WasmCompiledModule.fromTrusted(id: 'demo', byteLength: 3);

      expect(module, WasmCompiledModule.fromTrusted(id: 'demo', byteLength: 3));
      expect(
        module.hashCode,
        WasmCompiledModule.fromTrusted(id: 'demo', byteLength: 3).hashCode,
      );

      final longer = module.copyWith(byteLength: 4);
      expect(longer.id, 'demo');
      expect(longer.byteLength, 4);
      expect(longer, isNot(module));
    });

    test('round-trips through its wire codec', () {
      final module = WasmCompiledModule.fromTrusted(id: 'demo', byteLength: 3);

      final decoded = WasmCompiledModule.fromWire(module.toWire());

      expect(decoded.valueOrNull, module);
    });
  });
}
