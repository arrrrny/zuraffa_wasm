// The isolate platform as a WasmPort: compile a real module, invoke it, unload.
import 'package:test/test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm_platform_interface/zuraffa_wasm_platform_interface.dart';

import 'support/wasm_builder.dart';

void main() {
  final context = ZfaContext.root();

  test(
    'compile stores the module, invoke executes it, unload releases it',
    () async {
      final platform = IsolateWasmPlatform();
      final bytes =
          (WasmModuleBuilder()..addFunction(
                WasmFunction(
                  export: 'add',
                  params: [WasmType.i32, WasmType.i32],
                  results: [WasmType.i32],
                  body: [0x20, 0x00, 0x20, 0x01, 0x6A],
                ),
              ))
              .build();

      final compiled = await platform.compile(
        id: 'demo',
        bytes: bytes,
        context: context,
      );
      expect(compiled.valueOrNull?.id, 'demo');
      expect(compiled.valueOrNull?.byteLength, bytes.lengthInBytes);

      final values = await platform.invoke(
        id: 'demo',
        export: 'add',
        args: const [WasmI32(1), WasmI32(41)],
        context: context,
      );
      expect((values.valueOrNull!.single as WasmI32).value, 42);

      await platform.unload(id: 'demo', context: context);
      final afterUnload = await platform.invoke(
        id: 'demo',
        export: 'add',
        context: context,
      );
      expect(afterUnload.errorOrNull?.code, 'not_compiled');
    },
  );

  test('a cancelled context never reaches the isolate', () async {
    final platform = IsolateWasmPlatform();
    final cancellation = CancellationToken()..cancel();
    final result = await platform.invoke(
      id: 'demo',
      export: 'add',
      context: ZfaContext.root(cancellation: cancellation),
    );

    expect(result.errorOrNull, isA<CancelledFailure>());
  });
}
