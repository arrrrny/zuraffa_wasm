part of '../wasm_engine.dart';

// Execution: the VM loop, control flow, stack helpers and the
// WasmValue conversions between the wire types and the engine's _Value.

List<_Value> _execute(WasmEngine engine, int functionIndex, List<_Value> args) {
  if (engine._depth > 128) {
    throw const WasmEngineException(
      'wasm_trap',
      'The call stack is exhausted.',
    );
  }
  engine._depth++;
  try {
    final type = engine._types[engine._functionTypes[functionIndex]];
    final code = engine._codes[functionIndex];
    final instructions = code.instructions;
    final locals = <_Value?>[...args];
    locals.addAll(List<_Value?>.filled(code.localTypes.length, null));
    final stack = <_Value>[];
    final frames = <_Frame>[_Frame.function(type.results.length)];
    var pc = 0;
    while (true) {
      if (--engine._fuel < 0) {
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
          throw const WasmEngineException('wasm_trap', 'unreachable executed.');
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
          final calleeType = engine._types[engine._functionTypes[callee]];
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
          stack.addAll(_execute(engine, callee, callArgs));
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
    engine._depth--;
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

int _blockArity(int blockType) => switch (blockType) {
  0x40 => 0,
  0x7F || 0x7E || 0x7D || 0x7C => 1,
  _ => throw WasmEngineException(
    'wasm_invalid_module',
    'Unsupported block type 0x${blockType.toRadixString(16)}.',
  ),
};

List<_Value> _takeResults(List<_Value> stack, int arity) {
  if (stack.length < arity) {
    throw const WasmEngineException(
      'wasm_trap',
      'The operand stack underflowed.',
    );
  }
  return stack.sublist(stack.length - arity);
}

_Value _pop(List<_Value> stack) {
  if (stack.isEmpty) {
    throw const WasmEngineException(
      'wasm_trap',
      'The operand stack underflowed.',
    );
  }
  return stack.removeLast();
}

int _popI32(List<_Value> stack) {
  final value = _pop(stack);
  if (value.kind != WasmKind.i32) {
    throw const WasmEngineException(
      'wasm_trap',
      'Expected an i32 on the operand stack.',
    );
  }
  return value.value as int;
}

BigInt _popI64(List<_Value> stack) {
  final value = _pop(stack);
  if (value.kind != WasmKind.i64) {
    throw const WasmEngineException(
      'wasm_trap',
      'Expected an i64 on the operand stack.',
    );
  }
  return value.value as BigInt;
}

double _popF64(List<_Value> stack) {
  final value = _pop(stack);
  if (value.kind != WasmKind.f64 && value.kind != WasmKind.f32) {
    throw const WasmEngineException(
      'wasm_trap',
      'Expected a float on the operand stack.',
    );
  }
  return value.value as double;
}

_Value _fromWasmValue(WasmValue value) => switch (value) {
  WasmI32(:final value) => _Value(WasmKind.i32, value),
  WasmI64(:final value) => _Value(WasmKind.i64, value),
  WasmF32(:final value) => _Value(WasmKind.f32, value),
  WasmF64(:final value) => _Value(WasmKind.f64, value),
};

WasmValue _toWasmValue(_Value value) => switch (value.kind) {
  WasmKind.i32 => WasmI32(value.value as int),
  WasmKind.i64 => WasmI64(value.value as BigInt),
  WasmKind.f32 => WasmF32(value.value as double),
  WasmKind.f64 => WasmF64(value.value as double),
};
