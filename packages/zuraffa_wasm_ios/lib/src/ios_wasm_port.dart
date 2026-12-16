import 'dart:typed_data';

import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm_platform_interface/zuraffa_wasm_platform_interface.dart';

import 'ios_wasm_channel.dart';

/// iOS [WasmPort] over the typed [IosWasmChannel].
///
/// It is also the iOS implementation of [ZuraffaWasmPlatform]:
/// [registerWith] installs it into the platform slot. The channel stays
/// injected because this package is pure Dart — there is no Flutter engine
/// here to build a MethodChannel from.
class IosWasmPort extends ZuraffaWasmPlatform {
  final IosWasmChannel channel;

  IosWasmPort({required this.channel});

  /// Installs the iOS adapter as the platform implementation.
  ///
  /// Without a [channel] there is nothing native to call, so the call is a
  /// no-op and the default isolate implementation stays installed.
  static void registerWith({IosWasmChannel? channel}) {
    if (channel == null) return;
    ZuraffaWasmPlatform.instance = IosWasmPort(channel: channel);
  }

  @override
  Future<Result<bool, AppFailure>> isSupported(ZfaContext context) async {
    final result = await channel.call('isSupported', const {}, context);
    return result.map((payload) => payload?['supported'] == true);
  }

  @override
  Future<Result<CompiledWasmModule, AppFailure>> compile({
    required String id,
    required Uint8List bytes,
    required ZfaContext context,
  }) async {
    final result = await channel.call('compile', {
      'id': id,
      'bytes': bytes,
    }, context);
    return result.map(
      (payload) => CompiledWasmModule(
        id: id,
        byteLength:
            (payload?['byteLength'] as num?)?.toInt() ?? bytes.lengthInBytes,
      ),
    );
  }

  @override
  Future<Result<List<WasmValue>, AppFailure>> invoke({
    required String id,
    required String export,
    List<WasmValue> args = const [],
    required ZfaContext context,
  }) async {
    final result = await channel.call('invoke', {
      'id': id,
      'export': export,
      'args': [for (final arg in args) arg.encode()],
    }, context);
    return decodeWasmValues(result);
  }

  @override
  Future<Result<void, AppFailure>> unload({
    required String id,
    required ZfaContext context,
  }) async {
    final result = await channel.call('unload', {'id': id}, context);
    return unloadWasmModule(result);
  }

  @override
  Future<void> dispose() async {}
}
