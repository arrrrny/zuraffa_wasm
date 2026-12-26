/// A real WebAssembly interpreter for the numeric subset the wasm port
/// executes.
///
/// The engine decodes the binary format (type, function, export and code
/// sections), validates it, and executes exported functions with structured
/// control flow (`block`/`loop`/`if`/`br`/`br_if`/`call`/`return`) over the
/// four numeric value types. It is pure Dart with no I/O, so the isolate
/// runtime can run it off the main isolate unchanged.
///
/// The subset is deliberately documented: no memory, no tables, no imports,
/// no globals, no reference types. A module outside it is rejected with a
/// typed [WasmEngineException] instead of mis-executing.
library;

import 'dart:typed_data';

import 'wasm_value.dart';

part 'wasm_engine/wasm_types.dart';
part 'wasm_engine/wasm_decoder.dart';
part 'wasm_engine/wasm_executor.dart';
part 'wasm_engine/wasm_numeric.dart';

/// A decoded, validated WebAssembly module that executes its exports.
class WasmEngine {
  WasmEngine(this._bytes, {this.instructionBudget = 100000000}) {
    _parse(this);
  }

  final List<int> _bytes;

  /// The cap on instructions one [invoke] may execute before it traps.
  final int instructionBudget;
  final List<_FuncType> _types = [];
  final List<int> _functionTypes = [];
  final Map<String, int> _exports = {};
  final List<_Code> _codes = [];

  int _fuel = 0;
  int _depth = 0;

  /// The names of the exported functions this engine can invoke.
  Iterable<String> get exports => _exports.keys;

  /// Executes the export [export] with [args] and answers its results.
  ///
  /// Throws [WasmEngineException] for an unknown export, a mismatched
  /// argument, an invalid module or a trap.
  List<WasmValue> invoke(String export, List<WasmValue> args) {
    final index = _exports[export];
    if (index == null) {
      throw WasmEngineException(
        'wasm_export_not_found',
        'The module exports no function "$export".',
      );
    }
    final type = _types[_functionTypes[index]];
    if (args.length != type.params.length) {
      throw WasmEngineException(
        'wasm_argument_mismatch',
        'The export "$export" takes ${type.params.length} argument(s), '
            'got ${args.length}.',
      );
    }
    final values = <_Value>[];
    for (var i = 0; i < args.length; i++) {
      final value = _fromWasmValue(args[i]);
      if (value.kind != type.params[i]) {
        throw WasmEngineException(
          'wasm_argument_mismatch',
          'Argument $i of "$export" is ${type.params[i].name}, '
              'got ${value.kind.name}.',
        );
      }
      values.add(value);
    }
    _fuel = instructionBudget;
    _depth = 0;
    final results = _execute(this, index, values);
    for (var i = 0; i < results.length; i++) {
      if (results[i].kind != type.results[i]) {
        throw const WasmEngineException(
          'wasm_trap',
          'The function returned a value of the wrong type.',
        );
      }
    }
    return [for (final result in results) _toWasmValue(result)];
  }
}
