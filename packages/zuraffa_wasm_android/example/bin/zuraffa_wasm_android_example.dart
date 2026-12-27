// Self-verifying offline example for zuraffa_wasm_android (REQ-06).

import 'dart:io';
import 'dart:typed_data';

import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm_android/zuraffa_wasm_android.dart';
import 'package:zuraffa_wasm_platform_interface/zuraffa_wasm_platform_interface.dart';

void _check(bool condition, String message) {
  if (!condition) {
    throw StateError(message);
  }
}

Future<void> main() async {
  final ctx = ZfaContext.root();

  // Null channel registerWith is a no-op leaving the default instance intact.
  final defaultBefore = ZuraffaWasmPlatform.instance;
  AndroidWasmPort.registerWith(channel: null);
  _check(
    identical(ZuraffaWasmPlatform.instance, defaultBefore),
    'registerWith(null) should keep existing platform instance',
  );

  // Unknown error code preserved verbatim.
  final mapped = mapAndroidWasmFailure('android_custom', 'detail');
  _check(
    mapped is UnexpectedFailure && mapped.code == 'android_custom',
    'mapAndroidWasmFailure lost unknown code: $mapped',
  );

  // Missing supported key defaults safely to false.
  final emptyChannel = AndroidWasmChannel(invoke: (method, args) => const {});
  final emptyPort = AndroidWasmPort(channel: emptyChannel);
  final emptySup = await emptyPort.isSupported(ctx);
  _check(
    emptySup.isOk && emptySup.valueOrNull == false,
    'Missing supported key should evaluate to false',
  );

  // Full offline lifecycle over fake AndroidWasmChannel.
  final fakeChannel = AndroidWasmChannel(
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
  AndroidWasmPort.registerWith(channel: fakeChannel);
  final port = ZuraffaWasmPlatform.instance;
  _check(
    port is AndroidWasmPort,
    'registerWith did not install AndroidWasmPort',
  );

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

  // Cancelled context short-circuits.
  final token = CancellationToken()..cancel('stopped');
  final cancelled = await port.invoke(
    id: 'm1',
    export: 'add',
    context: ZfaContext.root(cancellation: token),
  );
  _check(cancelled.isErr, 'cancelled context should return Err');

  await port.dispose();
  await ZuraffaWasmPlatform.resetForTesting();
  stdout.writeln('[PASS] REQ-06: Android Adapter Offline Verification');
  stdout.writeln('ALL CHECKS PASSED');
}
