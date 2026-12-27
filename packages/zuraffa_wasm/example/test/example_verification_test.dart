import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm/zuraffa_wasm.dart';
import 'package:zuraffa_wasm_example/main.dart';
import 'package:zuraffa_wasm_platform_interface/testing.dart';

void main() {
  final ctx = ZfaContext.root();

  test('REQ-01: WasmCallConfig & WasmCompiledModule Zorphy archetypes', () {
    final config = WasmCallConfigValues.fromValues(
      moduleId: 'mod-1',
      export: 'add',
      args: const [WasmI32(10), WasmI32(32)],
    );
    expect(config.moduleId, 'mod-1');
    expect(config.export, 'add');
    expect(config.values.length, 2);

    // Wire & JSON round-trip + copyWith + Fields + Lenses + MockData.
    expect(
      WasmCallConfig.fromJson(config.toJson()).valueOrNull,
      equals(config),
    );
    expect(
      WasmCallConfig.fromWire(config.toWire()).valueOrNull,
      equals(config),
    );
    final copiedCfg = config.copyWith(export: 'sub');
    expect(copiedCfg.export, 'sub');
    expect(WasmCallConfigFields.all.length, 3);
    expect(WasmCallConfig.lenses.moduleId.get(config), 'mod-1');
    expect(WasmCallConfigMockData.single().moduleId, isNotEmpty);

    const mod = WasmCompiledModule.fromTrusted(id: 'mod-1', byteLength: 41);
    expect(WasmCompiledModule.fromJson(mod.toJson()).valueOrNull, equals(mod));
    expect(WasmCompiledModule.fromWire(mod.toWire()).valueOrNull, equals(mod));
    final copiedMod = mod.copyWith(byteLength: 64);
    expect(copiedMod.byteLength, 64);
    expect(WasmCompiledModuleFields.all.length, 2);
    expect(WasmCompiledModule.lenses.id.get(mod), 'mod-1');
    expect(WasmCompiledModuleMockData.single().id, isNotEmpty);

    // ignore: avoid_print
    print(
      '[PASS] REQ-01: WasmCallConfig & WasmCompiledModule Zorphy archetypes',
    );
  });

  test('REQ-02: WasmModule, WasmService & UnwiredWasmPort lifecycle', () async {
    // WORKAROUND(federated-plugin-metadata): https://github.com/arrrrny/zuraffa_wasm/issues/32 — .workarounds/federated-plugin-metadata/workaround.md
    // flutter test emits 3 missing-default-plugin warnings because sibling pubspecs omit flutter.plugin.platforms metadata.
    const unwired = UnwiredWasmPort();
    expect((await unwired.isSupported(ctx)).isErr, isTrue);
    expect(
      (await unwired.compile(
        id: 'm1',
        bytes: Uint8List(4),
        context: ctx,
      )).isErr,
      isTrue,
    );
    expect(
      (await unwired.invoke(id: 'm1', export: 'add', context: ctx)).isErr,
      isTrue,
    );
    expect((await unwired.unload(id: 'm1', context: ctx)).isErr, isTrue);

    final fake = FakeZuraffaWasmPlatform()..values = const [WasmI32(42)];
    final module = WasmModule(port: fake);
    expect(module.id, isNotEmpty);
    expect((await module.start(ctx)).isOk, isTrue);
    final service = module.service!;
    expect((await service.supported(ctx)).valueOrNull, isTrue);
    final comp = await service.compile(
      id: 'm1',
      bytes: Uint8List.fromList([0, 97, 115, 109]),
      context: ctx,
    );
    expect(comp.isOk, isTrue);
    final res = await service.call(
      config: WasmCallConfigValues.fromValues(
        moduleId: 'm1',
        export: 'add',
        args: const [WasmI32(20), WasmI32(22)],
      ),
      context: ctx,
    );
    expect(res.isOk, isTrue);
    expect((res.valueOrNull!.single as WasmI32).value, 42);
    expect((await service.unload(id: 'm1', context: ctx)).isOk, isTrue);
    await module.stop();
    await module.stop(); // idempotent

    // ignore: avoid_print
    print('[PASS] REQ-02: WasmModule, WasmService & UnwiredWasmPort lifecycle');
    // ignore: avoid_print
    print('ALL CHECKS PASSED');
  });

  testWidgets('example app renders and probes injected port', (tester) async {
    await tester.pumpWidget(
      ZuraffaWasmExampleApp(port: FakeZuraffaWasmPlatform()),
    );
    expect(find.text('Idle'), findsOneWidget);
    await tester.tap(find.text('Probe WasmPort'));
    await tester.pumpAndSettle();
    expect(find.text('Supported: true'), findsOneWidget);
  });
}
