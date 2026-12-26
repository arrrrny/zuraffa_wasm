part of '../wasm_engine.dart';

// Value model and byte reader for the wasm engine: the exception,
// value kinds, decoded function/type/code/frame records and the LEB128
// reader the decoders share.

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
