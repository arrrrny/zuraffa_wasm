import 'package:zuraffa_core/zuraffa_core.dart';

import 'wasm_exception.dart';
import 'wasm_value.dart';

/// Decodes the `values` list of an invoke payload into typed [WasmValue]s.
///
/// Shared by every federated adapter so the decode contract (including the
/// `malformed_value` mapping for undecodable payloads) cannot drift.
Result<List<WasmValue>, AppFailure> decodeWasmValues(
  Result<Map<String, Object?>?, AppFailure> result,
) => result.flatMap((payload) {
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

/// Narrows an unload payload result to `Result<void, AppFailure>`.
Result<void, AppFailure> unloadWasmModule(
  Result<Map<String, Object?>?, AppFailure> result,
) => switch (result) {
  Ok() => const Ok<void, AppFailure>(null),
  Err(:final failure) => Err<void, AppFailure>(failure),
};
