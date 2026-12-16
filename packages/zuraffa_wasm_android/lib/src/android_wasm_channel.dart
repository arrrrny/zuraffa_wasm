import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm_platform_interface/zuraffa_wasm_platform_interface.dart';

import 'android_wasm_failure.dart';

/// The Android channel: the shared
/// [PlatformWasmEnvelope] machinery with the Android
/// taxonomy as a pure data set.
class AndroidWasmChannel {
  final ChannelInvoke invoke;
  final Duration timeout;

  const AndroidWasmChannel({
    required this.invoke,
    this.timeout = const Duration(seconds: 30),
  });

  Future<Result<Map<String, Object?>?, AppFailure>> call(
    String method,
    Map<String, Object?> args,
    ZfaContext context,
  ) => PlatformWasmEnvelope(
    invoke: invoke,
    timeout: timeout,
    mapNativeError: mapAndroidWasmFailure,
  ).call(method, args, context);
}
