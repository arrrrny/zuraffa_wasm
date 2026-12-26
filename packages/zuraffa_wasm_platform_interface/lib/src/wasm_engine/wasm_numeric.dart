part of '../wasm_engine.dart';

// Numeric opcode implementation: i32/i64/f32/f64 arithmetic and
// comparisons, plus the f32 rounding and 64-bit mask helpers.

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

final BigInt _mask64 = (BigInt.one << 64) - BigInt.one;

double _f32(double value) {
  final list = Float32List(1)..[0] = value;
  return list[0];
}
