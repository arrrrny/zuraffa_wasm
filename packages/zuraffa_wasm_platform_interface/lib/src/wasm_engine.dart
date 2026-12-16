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

/// A typed engine failure: bad module bytes, a trap, or a bad invocation.
class WasmEngineException implements Exception {
  const WasmEngineException(this.code, this.message);

  /// The stable failure code (`wasm_invalid_module`, `wasm_trap`,
  /// `wasm_export_not_found`, `wasm_argument_mismatch`).
  final String code;

  /// The human-readable diagnosis.
  final String message;

  @override
  String toString() => 'WasmEngineException($code): $message';
}

/// The value types the engine executes.
enum WasmKind {
  /// 32-bit integer, held as a signed Dart `int`.
  i32,

  /// 64-bit integer, held as a signed [BigInt].
  i64,

  /// 32-bit float, held as a [double].
  f32,

  /// 64-bit float, held as a [double].
  f64,
}

/// One typed value on the operand stack.
class _Value {
  const _Value(this.kind, this.value);

  final WasmKind kind;
  final Object value;

  @override
  String toString() => '$kind($value)';
}

/// The decoded signature of one function type.
class _FuncType {
  const _FuncType(this.params, this.results);

  final List<WasmKind> params;
  final List<WasmKind> results;
}

/// One decoded instruction.
class _Instruction {
  _Instruction(this.op, {this.arg, this.literal});

  final int op;

  /// The block type, local index, function index or branch depth.
  final int? arg;

  /// The const immediate.
  final Object? literal;

  /// For openers and `else`: the index of the matching `end`.
  int? matchEnd;

  /// For `if`: the index of the matching `else`.
  int? matchElse;
}

/// One decoded function body.
class _Code {
  _Code(this.localTypes, this.instructions);

  final List<WasmKind> localTypes;
  final List<_Instruction> instructions;
}

/// The structured-control frame of one runtime activation.
enum _FrameKind { function, block, loop, ifBranch }

class _Frame {
  _Frame.function(this.resultArity)
    : kind = _FrameKind.function,
      branchArity = resultArity,
      stackHeight = 0,
      startPc = 0,
      endPc = 0;

  _Frame.block(this.stackHeight, this.resultArity, this.endPc)
    : kind = _FrameKind.block,
      branchArity = resultArity,
      startPc = 0;

  _Frame.loop(this.stackHeight, this.resultArity, this.startPc)
    : kind = _FrameKind.loop,
      // In the MVP a branch to a loop label passes the loop's parameters,
      // which are always empty.
      branchArity = 0,
      endPc = 0;

  _Frame.ifBranch(this.stackHeight, this.resultArity, this.endPc)
    : kind = _FrameKind.ifBranch,
      branchArity = resultArity,
      startPc = 0;

  final _FrameKind kind;
  final int stackHeight;
  final int resultArity;
  final int branchArity;
  final int startPc;
  final int endPc;
}

/// A byte reader over a module or a section.
class _Reader {
  _Reader(this.bytes);

  final List<int> bytes;
  int offset = 0;

  bool get done => offset >= bytes.length;
  int get remaining => bytes.length - offset;

  int u8() {
    if (offset >= bytes.length) {
      throw const WasmEngineException(
        'wasm_invalid_module',
        'Unexpected end of module bytes.',
      );
    }
    return bytes[offset++];
  }

  List<int> take(int count) {
    if (remaining < count) {
      throw const WasmEngineException(
        'wasm_invalid_module',
        'A section declares more bytes than the module holds.',
      );
    }
    final slice = bytes.sublist(offset, offset + count);
    offset += count;
    return slice;
  }

  int u32() {
    var result = 0;
    var shift = 0;
    while (true) {
      final byte = u8();
      result |= (byte & 0x7F) << shift;
      if (byte & 0x80 == 0) return result;
      shift += 7;
      if (shift > 35) {
        throw const WasmEngineException(
          'wasm_invalid_module',
          'A LEB128 integer is too long.',
        );
      }
    }
  }

  int s32() => _signed(32).toInt().toSigned(32);

  BigInt s64() => _signed(64).toSigned(64);

  BigInt _signed(int bits) {
    var result = BigInt.zero;
    var shift = 0;
    while (true) {
      final byte = u8();
      result |= BigInt.from(byte & 0x7F) << shift;
      shift += 7;
      if (byte & 0x80 == 0) {
        if (shift < bits && byte & 0x40 != 0) {
          result -= BigInt.one << shift;
        }
        return result;
      }
      if (shift > bits + 7) {
        throw const WasmEngineException(
          'wasm_invalid_module',
          'A signed LEB128 integer is too long.',
        );
      }
    }
  }

  double f32() {
    final raw = Uint8List.fromList(take(4));
    return ByteData.sublistView(raw).getFloat32(0, Endian.little);
  }

  double f64() {
    final raw = Uint8List.fromList(take(8));
    return ByteData.sublistView(raw).getFloat64(0, Endian.little);
  }
}

/// A decoded, validated WebAssembly module that executes its exports.
class WasmEngine {
  WasmEngine(this._bytes, {this.instructionBudget = 100000000}) {
    _parse();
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
    final results = _execute(index, values);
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

  // ---------------------------------------------------------------------------
  // Decoding
  // ---------------------------------------------------------------------------

  void _parse() {
    final reader = _Reader(_bytes);
    if (reader.u8() != 0x00 ||
        reader.u8() != 0x61 ||
        reader.u8() != 0x73 ||
        reader.u8() != 0x6D) {
      throw const WasmEngineException(
        'wasm_invalid_module',
        'The bytes are not a WebAssembly module (bad magic).',
      );
    }
    // The version is four fixed little-endian bytes, not LEB128.
    final version = reader.take(4);
    if (version[0] != 1 ||
        version[1] != 0 ||
        version[2] != 0 ||
        version[3] != 0) {
      throw const WasmEngineException(
        'wasm_invalid_module',
        'Unsupported WebAssembly version.',
      );
    }
    while (!reader.done) {
      final id = reader.u8();
      final size = reader.u32();
      final section = _Reader(reader.take(size));
      switch (id) {
        case 1:
          _parseTypes(section);
        case 3:
          _parseFunctions(section);
        case 7:
          _parseExports(section);
        case 10:
          _parseCodes(section);
        default:
          // Every other section (import, table, memory, global, start,
          // element, data, custom, ...) is outside the subset: skipping it
          // keeps the module structurally readable, and any instruction
          // that would need it is rejected at decode time.
          break;
      }
    }
    if (_functionTypes.length != _codes.length) {
      throw const WasmEngineException(
        'wasm_invalid_module',
        'The function and code sections have different lengths.',
      );
    }
    for (final typeIndex in _functionTypes) {
      if (typeIndex >= _types.length) {
        throw const WasmEngineException(
          'wasm_invalid_module',
          'A function names a type the type section does not define.',
        );
      }
    }
    for (var i = 0; i < _codes.length; i++) {
      final localCount =
          _types[_functionTypes[i]].params.length + _codes[i].localTypes.length;
      for (final instruction in _codes[i].instructions) {
        if ((instruction.op == 0x20 ||
                instruction.op == 0x21 ||
                instruction.op == 0x22) &&
            instruction.arg! >= localCount) {
          throw const WasmEngineException(
            'wasm_invalid_module',
            'A local index is out of range.',
          );
        }
      }
    }
  }

  void _parseTypes(_Reader reader) {
    final count = reader.u32();
    for (var i = 0; i < count; i++) {
      if (reader.u8() != 0x60) {
        throw const WasmEngineException(
          'wasm_invalid_module',
          'A type entry is not a function type.',
        );
      }
      final params = _valueTypes(reader);
      final results = _valueTypes(reader);
      _types.add(_FuncType(params, results));
    }
  }

  List<WasmKind> _valueTypes(_Reader reader) {
    final count = reader.u32();
    return [for (var i = 0; i < count; i++) _valueType(reader.u8())];
  }

  WasmKind _valueType(int code) => switch (code) {
    0x7F => WasmKind.i32,
    0x7E => WasmKind.i64,
    0x7D => WasmKind.f32,
    0x7C => WasmKind.f64,
    _ => throw WasmEngineException(
      'wasm_invalid_module',
      'Unsupported value type 0x${code.toRadixString(16)}.',
    ),
  };

  void _parseFunctions(_Reader reader) {
    final count = reader.u32();
    for (var i = 0; i < count; i++) {
      _functionTypes.add(reader.u32());
    }
  }

  void _parseExports(_Reader reader) {
    final count = reader.u32();
    for (var i = 0; i < count; i++) {
      final nameLength = reader.u32();
      final name = String.fromCharCodes(reader.take(nameLength));
      final kind = reader.u8();
      final index = reader.u32();
      // Only function exports are executable in this subset; other export
      // kinds (memory, table, global) are not part of it.
      if (kind == 0x00) _exports[name] = index;
    }
  }

  void _parseCodes(_Reader reader) {
    final count = reader.u32();
    for (var i = 0; i < count; i++) {
      final size = reader.u32();
      final body = _Reader(reader.take(size));
      final localGroups = body.u32();
      final locals = <WasmKind>[];
      for (var group = 0; group < localGroups; group++) {
        final localCount = body.u32();
        final kind = _valueType(body.u8());
        for (var local = 0; local < localCount; local++) {
          locals.add(kind);
        }
      }
      final instructions = <_Instruction>[];
      while (!body.done) {
        instructions.add(_decodeInstruction(body));
      }
      _matchControl(instructions);
      _codes.add(_Code(locals, instructions));
    }
  }

  _Instruction _decodeInstruction(_Reader reader) {
    final op = reader.u8();
    switch (op) {
      case 0x02 || 0x03 || 0x04:
        return _Instruction(op, arg: reader.u8());
      case 0x0C || 0x0D || 0x10 || 0x20 || 0x21 || 0x22:
        return _Instruction(op, arg: reader.u32());
      case 0x41:
        return _Instruction(op, literal: reader.s32());
      case 0x42:
        return _Instruction(op, literal: reader.s64());
      case 0x43:
        return _Instruction(op, literal: reader.f32());
      case 0x44:
        return _Instruction(op, literal: reader.f64());
      case 0x00 ||
          0x01 ||
          0x05 ||
          0x0B ||
          0x0F ||
          0x1A ||
          0x1B ||
          0x45 ||
          0x46 ||
          0x47 ||
          0x48 ||
          0x49 ||
          0x4A ||
          0x4B ||
          0x4C ||
          0x4D ||
          0x4E ||
          0x4F ||
          0x50 ||
          0x51 ||
          0x52 ||
          0x61 ||
          0x62 ||
          0x63 ||
          0x64 ||
          0x6A ||
          0x6B ||
          0x6C ||
          0x6D ||
          0x6E ||
          0x6F ||
          0x70 ||
          0x71 ||
          0x72 ||
          0x73 ||
          0x74 ||
          0x75 ||
          0x76 ||
          0x77 ||
          0x78 ||
          0x7C ||
          0x7D ||
          0x7E ||
          0x7F ||
          0x80 ||
          0x81 ||
          0x82 ||
          0x83 ||
          0x84 ||
          0x85 ||
          0x92 ||
          0x93 ||
          0x94 ||
          0x95 ||
          0xA0 ||
          0xA1 ||
          0xA2 ||
          0xA3:
        return _Instruction(op);
      default:
        throw WasmEngineException(
          'wasm_invalid_module',
          'Unsupported instruction 0x${op.toRadixString(16)}.',
        );
    }
  }

  static void _matchControl(List<_Instruction> instructions) {
    final open = <int>[];
    for (var index = 0; index < instructions.length; index++) {
      final instruction = instructions[index];
      switch (instruction.op) {
        case 0x02 || 0x03 || 0x04:
          open.add(index);
        case 0x05:
          if (open.isEmpty) {
            throw const WasmEngineException(
              'wasm_invalid_module',
              'An else has no matching if.',
            );
          }
          instructions[open.last].matchElse = index;
        case 0x0B:
          if (open.isNotEmpty) {
            final opener = open.removeLast();
            instructions[opener].matchEnd = index;
            if (instructions[opener].matchElse != null) {
              instructions[instructions[opener].matchElse!].matchEnd = index;
            }
          }
      }
    }
    if (open.isNotEmpty) {
      throw const WasmEngineException(
        'wasm_invalid_module',
        'A block is never closed.',
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Execution
  // ---------------------------------------------------------------------------

  List<_Value> _execute(int functionIndex, List<_Value> args) {
    if (_depth > 128) {
      throw const WasmEngineException(
        'wasm_trap',
        'The call stack is exhausted.',
      );
    }
    _depth++;
    try {
      final type = _types[_functionTypes[functionIndex]];
      final code = _codes[functionIndex];
      final instructions = code.instructions;
      final locals = <_Value?>[...args];
      locals.addAll(List<_Value?>.filled(code.localTypes.length, null));
      final stack = <_Value>[];
      final frames = <_Frame>[_Frame.function(type.results.length)];
      var pc = 0;
      while (true) {
        if (--_fuel < 0) {
          throw const WasmEngineException(
            'wasm_trap',
            'The instruction budget was exhausted.',
          );
        }
        if (pc < 0 || pc >= instructions.length) {
          throw const WasmEngineException(
            'wasm_trap',
            'The program counter left the function body.',
          );
        }
        final instruction = instructions[pc++];
        switch (instruction.op) {
          case 0x00:
            throw const WasmEngineException(
              'wasm_trap',
              'unreachable executed.',
            );
          case 0x01:
            break;
          case 0x02:
            frames.add(
              _Frame.block(
                stack.length,
                _blockArity(instruction.arg!),
                instruction.matchEnd!,
              ),
            );
          case 0x03:
            frames.add(
              _Frame.loop(stack.length, _blockArity(instruction.arg!), pc),
            );
          case 0x04:
            final condition = _popI32(stack);
            final arity = _blockArity(instruction.arg!);
            if (condition != 0) {
              frames.add(
                _Frame.ifBranch(stack.length, arity, instruction.matchEnd!),
              );
            } else if (instruction.matchElse != null) {
              pc = instruction.matchElse! + 1;
              frames.add(
                _Frame.ifBranch(stack.length, arity, instruction.matchEnd!),
              );
            } else {
              pc = instruction.matchEnd! + 1;
            }
          case 0x05:
            final frame = frames.removeLast();
            final results = _takeResults(stack, frame.resultArity);
            stack.length = frame.stackHeight;
            stack.addAll(results);
            pc = instruction.matchEnd! + 1;
          case 0x0B:
            final frame = frames.removeLast();
            final results = _takeResults(stack, frame.resultArity);
            stack.length = frame.stackHeight;
            stack.addAll(results);
            if (frame.kind == _FrameKind.function) return results;
          case 0x0C:
            final target = _branch(instruction.arg!, stack, frames);
            if (target == null) return stack;
            pc = target;
          case 0x0D:
            final condition = _popI32(stack);
            if (condition != 0) {
              final target = _branch(instruction.arg!, stack, frames);
              if (target == null) return stack;
              pc = target;
            }
          case 0x0F:
            return _takeResults(stack, type.results.length);
          case 0x10:
            final callee = instruction.arg!;
            final calleeType = _types[_functionTypes[callee]];
            final callArgs = <_Value>[];
            for (var i = 0; i < calleeType.params.length; i++) {
              callArgs.insert(0, stack.removeLast());
            }
            for (var i = 0; i < callArgs.length; i++) {
              if (callArgs[i].kind != calleeType.params[i]) {
                throw const WasmEngineException(
                  'wasm_trap',
                  'A call argument has the wrong type.',
                );
              }
            }
            stack.addAll(_execute(callee, callArgs));
          case 0x1A:
            if (stack.isEmpty) {
              throw const WasmEngineException(
                'wasm_trap',
                'The operand stack underflowed.',
              );
            }
            stack.removeLast();
          case 0x1B:
            final condition = _popI32(stack);
            final second = _pop(stack);
            final first = _pop(stack);
            stack.add(condition != 0 ? first : second);
          case 0x20:
            final local = locals[instruction.arg!];
            if (local == null) {
              throw const WasmEngineException(
                'wasm_trap',
                'A local was read before it was set.',
              );
            }
            stack.add(local);
          case 0x21:
            locals[instruction.arg!] = _pop(stack);
          case 0x22:
            if (stack.isEmpty) {
              throw const WasmEngineException(
                'wasm_trap',
                'The operand stack underflowed.',
              );
            }
            locals[instruction.arg!] = stack.last;
          case 0x41:
            stack.add(_Value(WasmKind.i32, instruction.literal! as int));
          case 0x42:
            stack.add(_Value(WasmKind.i64, instruction.literal! as BigInt));
          case 0x43:
            stack.add(_Value(WasmKind.f32, instruction.literal! as double));
          case 0x44:
            stack.add(_Value(WasmKind.f64, instruction.literal! as double));
          default:
            _numeric(instruction.op, stack);
        }
      }
    } finally {
      _depth--;
    }
  }

  /// Applies one branch to [depth] and answers the next program counter, or
  /// `null` when the branch left the function.
  int? _branch(int depth, List<_Value> stack, List<_Frame> frames) {
    final targetIndex = frames.length - 1 - depth;
    if (targetIndex < 0) {
      throw const WasmEngineException(
        'wasm_trap',
        'A branch depth is out of range.',
      );
    }
    final target = frames[targetIndex];
    final results = _takeResults(stack, target.branchArity);
    stack.length = target.stackHeight;
    stack.addAll(results);
    if (target.kind == _FrameKind.function) {
      frames.removeRange(targetIndex, frames.length);
      return null;
    }
    if (target.kind == _FrameKind.loop) {
      frames.removeRange(targetIndex + 1, frames.length);
      return target.startPc;
    }
    frames.removeRange(targetIndex, frames.length);
    return target.endPc + 1;
  }

  static int _blockArity(int blockType) => switch (blockType) {
    0x40 => 0,
    0x7F || 0x7E || 0x7D || 0x7C => 1,
    _ => throw WasmEngineException(
      'wasm_invalid_module',
      'Unsupported block type 0x${blockType.toRadixString(16)}.',
    ),
  };

  static List<_Value> _takeResults(List<_Value> stack, int arity) {
    if (stack.length < arity) {
      throw const WasmEngineException(
        'wasm_trap',
        'The operand stack underflowed.',
      );
    }
    return stack.sublist(stack.length - arity);
  }

  static _Value _pop(List<_Value> stack) {
    if (stack.isEmpty) {
      throw const WasmEngineException(
        'wasm_trap',
        'The operand stack underflowed.',
      );
    }
    return stack.removeLast();
  }

  static int _popI32(List<_Value> stack) {
    final value = _pop(stack);
    if (value.kind != WasmKind.i32) {
      throw const WasmEngineException(
        'wasm_trap',
        'Expected an i32 on the operand stack.',
      );
    }
    return value.value as int;
  }

  static BigInt _popI64(List<_Value> stack) {
    final value = _pop(stack);
    if (value.kind != WasmKind.i64) {
      throw const WasmEngineException(
        'wasm_trap',
        'Expected an i64 on the operand stack.',
      );
    }
    return value.value as BigInt;
  }

  static double _popF64(List<_Value> stack) {
    final value = _pop(stack);
    if (value.kind != WasmKind.f64 && value.kind != WasmKind.f32) {
      throw const WasmEngineException(
        'wasm_trap',
        'Expected a float on the operand stack.',
      );
    }
    return value.value as double;
  }

  void _numeric(int op, List<_Value> stack) {
    switch (op) {
      // i32 comparisons.
      case 0x45:
        stack.add(_Value(WasmKind.i32, _popI32(stack) == 0 ? 1 : 0));
      case 0x46 ||
          0x47 ||
          0x48 ||
          0x49 ||
          0x4A ||
          0x4B ||
          0x4C ||
          0x4D ||
          0x4E ||
          0x4F:
        final right = _popI32(stack);
        final left = _popI32(stack);
        final unsignedLeft = left & 0xFFFFFFFF;
        final unsignedRight = right & 0xFFFFFFFF;
        final result = switch (op) {
          0x46 => left == right,
          0x47 => left != right,
          0x48 => left < right,
          0x49 => unsignedLeft < unsignedRight,
          0x4A => left > right,
          0x4B => unsignedLeft > unsignedRight,
          0x4C => left <= right,
          0x4D => unsignedLeft <= unsignedRight,
          0x4E => left >= right,
          _ => unsignedLeft >= unsignedRight,
        };
        stack.add(_Value(WasmKind.i32, result ? 1 : 0));
      // i64 comparisons.
      case 0x50:
        stack.add(_Value(WasmKind.i32, _popI64(stack) == BigInt.zero ? 1 : 0));
      case 0x51 || 0x52:
        final right = _popI64(stack);
        final left = _popI64(stack);
        stack.add(
          _Value(
            WasmKind.i32,
            (op == 0x51 ? left == right : left != right) ? 1 : 0,
          ),
        );
      // f64 comparisons.
      case 0x61 || 0x62 || 0x63 || 0x64:
        final right = _popF64(stack);
        final left = _popF64(stack);
        final result = switch (op) {
          0x61 => left == right,
          0x62 => left != right,
          0x63 => left < right,
          _ => left > right,
        };
        stack.add(_Value(WasmKind.i32, result ? 1 : 0));
      // i32 arithmetic.
      case 0x6A ||
          0x6B ||
          0x6C ||
          0x6D ||
          0x6E ||
          0x6F ||
          0x70 ||
          0x71 ||
          0x72 ||
          0x73 ||
          0x74 ||
          0x75 ||
          0x76 ||
          0x77 ||
          0x78:
        final right = _popI32(stack);
        final left = _popI32(stack);
        final int result;
        switch (op) {
          case 0x6A:
            result = left + right;
          case 0x6B:
            result = left - right;
          case 0x6C:
            result = left * right;
          case 0x6D:
            if (right == 0) {
              throw const WasmEngineException(
                'wasm_trap',
                'Integer division by zero.',
              );
            }
            if (left == -0x80000000 && right == -1) {
              throw const WasmEngineException('wasm_trap', 'Integer overflow.');
            }
            result = left ~/ right;
          case 0x6E:
            if (right == 0) {
              throw const WasmEngineException(
                'wasm_trap',
                'Integer division by zero.',
              );
            }
            result = (left & 0xFFFFFFFF) ~/ (right & 0xFFFFFFFF);
          case 0x6F:
            if (right == 0) {
              throw const WasmEngineException(
                'wasm_trap',
                'Integer division by zero.',
              );
            }
            result = left.remainder(right);
          case 0x70:
            if (right == 0) {
              throw const WasmEngineException(
                'wasm_trap',
                'Integer division by zero.',
              );
            }
            result = (left & 0xFFFFFFFF) % (right & 0xFFFFFFFF);
          case 0x71:
            result = left & right;
          case 0x72:
            result = left | right;
          case 0x73:
            result = left ^ right;
          case 0x74:
            result = left << (right & 31);
          case 0x75:
            result = left >> (right & 31);
          case 0x76:
            result = (left & 0xFFFFFFFF) >> (right & 31);
          case 0x77:
            final shift = right & 31;
            result =
                (left << shift) | ((left & 0xFFFFFFFF) >> ((32 - shift) & 31));
          default:
            final shift = right & 31;
            result =
                ((left & 0xFFFFFFFF) >> shift) | (left << ((32 - shift) & 31));
        }
        stack.add(_Value(WasmKind.i32, result.toSigned(32)));
      // i64 arithmetic.
      case 0x7C ||
          0x7D ||
          0x7E ||
          0x7F ||
          0x80 ||
          0x81 ||
          0x82 ||
          0x83 ||
          0x84 ||
          0x85:
        final right = _popI64(stack);
        final left = _popI64(stack);
        final BigInt result;
        switch (op) {
          case 0x7C:
            result = left + right;
          case 0x7D:
            result = left - right;
          case 0x7E:
            result = left * right;
          case 0x7F:
            if (right == BigInt.zero) {
              throw const WasmEngineException(
                'wasm_trap',
                'Integer division by zero.',
              );
            }
            result = left ~/ right;
          case 0x80:
            if (right == BigInt.zero) {
              throw const WasmEngineException(
                'wasm_trap',
                'Integer division by zero.',
              );
            }
            result = (left & _mask64) ~/ (right & _mask64);
          case 0x81:
            if (right == BigInt.zero) {
              throw const WasmEngineException(
                'wasm_trap',
                'Integer division by zero.',
              );
            }
            result = left.remainder(right);
          case 0x82:
            if (right == BigInt.zero) {
              throw const WasmEngineException(
                'wasm_trap',
                'Integer division by zero.',
              );
            }
            result = (left & _mask64).remainder(right & _mask64);
          case 0x83:
            result = left & right;
          case 0x84:
            result = left | right;
          default:
            result = left ^ right;
        }
        stack.add(_Value(WasmKind.i64, result.toSigned(64)));
      // f32 arithmetic.
      case 0x92 || 0x93 || 0x94 || 0x95:
        final right = _popF64(stack);
        final left = _popF64(stack);
        final result = switch (op) {
          0x92 => left + right,
          0x93 => left - right,
          0x94 => left * right,
          _ => left / right,
        };
        stack.add(_Value(WasmKind.f32, _f32(result)));
      // f64 arithmetic.
      case 0xA0 || 0xA1 || 0xA2 || 0xA3:
        final right = _popF64(stack);
        final left = _popF64(stack);
        final result = switch (op) {
          0xA0 => left + right,
          0xA1 => left - right,
          0xA2 => left * right,
          _ => left / right,
        };
        stack.add(_Value(WasmKind.f64, result));
      default:
        throw WasmEngineException(
          'wasm_trap',
          'Unsupported opcode 0x${op.toRadixString(16)} at runtime.',
        );
    }
  }

  static final BigInt _mask64 = (BigInt.one << 64) - BigInt.one;

  static double _f32(double value) {
    final list = Float32List(1)..[0] = value;
    return list[0];
  }

  static _Value _fromWasmValue(WasmValue value) => switch (value) {
    WasmI32(:final value) => _Value(WasmKind.i32, value),
    WasmI64(:final value) => _Value(WasmKind.i64, value),
    WasmF32(:final value) => _Value(WasmKind.f32, value),
    WasmF64(:final value) => _Value(WasmKind.f64, value),
  };

  static WasmValue _toWasmValue(_Value value) => switch (value.kind) {
    WasmKind.i32 => WasmI32(value.value as int),
    WasmKind.i64 => WasmI64(value.value as BigInt),
    WasmKind.f32 => WasmF32(value.value as double),
    WasmKind.f64 => WasmF64(value.value as double),
  };
}
