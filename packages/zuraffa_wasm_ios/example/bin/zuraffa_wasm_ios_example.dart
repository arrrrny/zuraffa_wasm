// Self-verifying offline example for zuraffa_wasm_ios (REQ-07).

import 'dart:io';
import 'dart:typed_data';

import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm_ios/zuraffa_wasm_ios.dart';
import 'package:zuraffa_wasm_platform_interface/zuraffa_wasm_platform_interface.dart';

void _check(bool condition, String message) {
  if (!condition) {
    throw StateError(message);
  }
}

Future<void> main() async {
  final ctx = ZfaContext.root();

  final defaultBefore = ZuraffaWasmPlatform.instance;
  IosWasmPort.registerWith(channel: null);
  _check(
    identical(ZuraffaWasmPlatform.instance, defaultBefore),
    'registerWith(null) should keep existing platform instance',
  );

  final mapped = mapIosWasmFailure('ios_custom', 'detail');
  _check(
    mapped is UnexpectedFailure && mapped.code == 'ios_custom',
    'mapIosWasmFailure lost unknown code: $mapped',
  );

  final fakeChannel = IosWasmChannel(
    invoke: (method, args) {
      return switch (method) {
        'isSupported' => const {'supported': true},
        'compile' => {'byteLength': (args['bytes'] as Uint8List).lengthInBytes},
        'invoke' => const {
          'values': [42],
        },
        'unload' => const <String, Object?>{},
        _ => const {
          'error': {'code': 'unknown_method', 'message': 'unsupported'},
        },
      };
    },
  );
  IosWasmPort.registerWith(channel: fakeChannel);
  final port = ZuraffaWasmPlatform.instance;
  _check(port is IosWasmPort, 'registerWith did not install IosWasmPort');

  _check(
    (await port.isSupported(ctx)).valueOrNull == true,
    'isSupported failed',
  );
  final compiled = await port.compile(
    id: 'm1',
    bytes: Uint8List.fromList([0, 97, 115, 109]),
    context: ctx,
  );
  _check(
    compiled.isOk && compiled.valueOrNull!.byteLength == 4,
    'compile failed',
  );
  final invoked = await port.invoke(
    id: 'm1',
    export: 'add',
    args: const [WasmI32(20), WasmI32(22)],
    context: ctx,
  );
  _check(
    invoked.isOk && (invoked.valueOrNull!.single as WasmI32).value == 42,
    'invoke failed',
  );
  _check((await port.unload(id: 'm1', context: ctx)).isOk, 'unload failed');

  final token = CancellationToken()..cancel('stopped');
  final cancelled = await port.invoke(
    id: 'm1',
    export: 'add',
    context: ZfaContext.root(cancellation: token),
  );
  _check(cancelled.isErr, 'cancelled context should return Err');

  await port.dispose();
  await ZuraffaWasmPlatform.resetForTesting();
  stdout.writeln('[PASS] REQ-07: iOS Adapter Offline Verification');
  stdout.writeln('ALL CHECKS PASSED');
}
