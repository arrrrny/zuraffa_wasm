import 'dart:convert';

import 'package:test/test.dart';
import 'package:zuraffa_wasm/zuraffa_wasm.dart';

void main() {
  group('WasmCallConfig', () {
    test('carries the module, export and args', () {
      final config = WasmCallConfigValues.fromValues(
        moduleId: 'demo',
        export: 'run',
        args: const [WasmI32(1)],
      );

      expect(config.moduleId, 'demo');
      expect(config.export, 'run');
      expect(config.args.single, 1);
      expect(config.values.single, isA<WasmI32>());
    });

    test('freezes the argument list it is handed', () {
      final args = <Object?>[const WasmI32(1).encode()];
      final config = WasmCallConfig.fromTrusted(
        moduleId: 'demo',
        export: 'run',
        args: args,
      );

      args.add(const WasmI32(2).encode());

      expect(config.args, hasLength(1));
      expect(() => config.args.add(1), throwsUnsupportedError);
    });

    test('is wire-safe: encoded args survive a JSON round trip', () {
      final config = WasmCallConfigValues.fromValues(
        moduleId: 'demo',
        export: 'run',
        args: [
          const WasmI32(1),
          WasmI64(BigInt.parse('9007199254740993')),
          const WasmF64(1.5),
        ],
      );

      final json =
          jsonDecode(jsonEncode(config.toJson())) as Map<String, dynamic>;
      final decoded = WasmCallConfig.fromJson(json);

      expect(decoded.valueOrNull?.args, config.args);
      expect(decoded.valueOrNull?.values.map((value) => value.runtimeType), [
        WasmI32,
        WasmI64,
        WasmF64,
      ]);
    });
  });
}
