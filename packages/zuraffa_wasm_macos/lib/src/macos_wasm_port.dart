import 'dart:typed_data';

import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm/zuraffa_wasm.dart';

import 'macos_wasm_channel.dart';

/// macOS [WasmPort] over the typed
/// [MacosWasmChannel].
class MacosWasmPort implements WasmPort {
  final MacosWasmChannel channel;

  const MacosWasmPort({required this.channel});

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
    return result.flatMap((payload) {
      final values = payload?['values'];
      if (values is! List) {
        return const Err<List<WasmValue>, AppFailure>(
          UnexpectedFailure(
            message: 'The invoke result carried no value list.',
            code: 'malformed_response',
          ),
        );
      }
      try {
        return Ok<List<WasmValue>, AppFailure>([
          for (final raw in values) WasmValue.decode(raw),
        ]);
      } on WasmException catch (error) {
        return Err<List<WasmValue>, AppFailure>(
          UnexpectedFailure(message: error.message, code: error.code),
        );
      }
    });
  }

  @override
  Future<Result<void, AppFailure>> unload({
    required String id,
    required ZfaContext context,
  }) async {
    final result = await channel.call('unload', {'id': id}, context);
    return switch (result) {
      Ok() => const Ok<void, AppFailure>(null),
      Err(:final failure) => Err<void, AppFailure>(failure),
    };
  }
}
