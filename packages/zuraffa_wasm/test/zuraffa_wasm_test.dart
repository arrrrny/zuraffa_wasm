import 'package:test/test.dart';
import 'package:zuraffa_wasm/zuraffa_wasm.dart';

void main() {
  test('the barrel exposes the service, module and boundary archetypes', () {
    expect(WasmModule.new, isA<Function>());
    expect(WasmService.new, isA<Function>());
    expect(WasmCompiledModule.fromTrusted, isA<Function>());
    expect(WasmCallConfig.fromTrusted, isA<Function>());
    // The platform contract is re-exported from the interface package.
    expect(WasmPort, isA<Type>());
  });
}
