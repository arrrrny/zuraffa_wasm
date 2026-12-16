import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm_platform_interface/zuraffa_wasm_platform_interface.dart';

import 'macos_wasm_failure.dart';

/// The macOS channel: the shared
/// [PlatformWasmEnvelope] machinery with the macOS
/// taxonomy as a pure data set.
class MacosWasmChannel {
  final ChannelInvoke invoke;
  final Duration timeout;

  const MacosWasmChannel({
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
    mapNativeError: mapMacosWasmFailure,
  ).call(method, args, context);
}
