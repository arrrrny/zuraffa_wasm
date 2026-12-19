import 'package:test/test.dart';
import 'package:zuraffa_wasm/zuraffa_wasm.dart';

void main() {
  group('WasmCallConfig', () {
    test('carries the module, export and args', () {
      final config = WasmCallConfig.fromTrusted(
        moduleId: 'demo',
        export: 'run',
        args: const [WasmI32(1)],
      );

      expect(config.moduleId, 'demo');
      expect(config.export, 'run');
      expect(config.args.single, isA<WasmI32>());
    });

    test('freezes the argument list it is handed', () {
      final args = <WasmValue>[const WasmI32(1)];
      final config = WasmCallConfig.fromTrusted(
        moduleId: 'demo',
        export: 'run',
        args: args,
      );

      args.add(const WasmI32(2));

      expect(config.args, hasLength(1));
      expect(() => config.args.add(const WasmI32(3)), throwsUnsupportedError);
    });
  });
}
