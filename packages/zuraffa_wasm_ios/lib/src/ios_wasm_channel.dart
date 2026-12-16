import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm_platform_interface/zuraffa_wasm_platform_interface.dart';

import 'ios_wasm_failure.dart';

/// The iOS channel: the shared
/// [PlatformWasmEnvelope] machinery with the iOS
/// taxonomy as a pure data set.
class IosWasmChannel {
  final ChannelInvoke invoke;
  final Duration timeout;

  const IosWasmChannel({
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
    mapNativeError: mapIosWasmFailure,
  ).call(method, args, context);
}
