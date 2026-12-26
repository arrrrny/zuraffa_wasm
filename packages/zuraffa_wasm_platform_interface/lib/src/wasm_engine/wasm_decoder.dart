part of '../wasm_engine.dart';

// Module decoding: section dispatch, type/function/export/code section
// parsers, instruction decoding and control-flow match pairing.

void _parse(WasmEngine engine) {
  final reader = _Reader(engine._bytes);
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
        _parseTypes(engine, section);
      case 3:
        _parseFunctions(engine, section);
      case 7:
        _parseExports(engine, section);
      case 10:
        _parseCodes(engine, section);
      default:
        // Every other section (import, table, memory, global, start,
        // element, data, custom, ...) is outside the subset: skipping it
        // keeps the module structurally readable, and any instruction
        // that would need it is rejected at decode time.
        break;
    }
  }
  if (engine._functionTypes.length != engine._codes.length) {
    throw const WasmEngineException(
      'wasm_invalid_module',
      'The function and code sections have different lengths.',
    );
  }
  for (final typeIndex in engine._functionTypes) {
    if (typeIndex >= engine._types.length) {
      throw const WasmEngineException(
        'wasm_invalid_module',
        'A function names a type the type section does not define.',
      );
    }
  }
  for (var i = 0; i < engine._codes.length; i++) {
    final localCount =
        engine._types[engine._functionTypes[i]].params.length +
        engine._codes[i].localTypes.length;
    for (final instruction in engine._codes[i].instructions) {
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

void _parseTypes(WasmEngine engine, _Reader reader) {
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
    engine._types.add(_FuncType(params, results));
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

void _parseFunctions(WasmEngine engine, _Reader reader) {
  final count = reader.u32();
  for (var i = 0; i < count; i++) {
    engine._functionTypes.add(reader.u32());
  }
}

void _parseExports(WasmEngine engine, _Reader reader) {
  final count = reader.u32();
  for (var i = 0; i < count; i++) {
    final nameLength = reader.u32();
    final name = String.fromCharCodes(reader.take(nameLength));
    final kind = reader.u8();
    final index = reader.u32();
    // Only function exports are executable in this subset; other export
    // kinds (memory, table, global) are not part of it.
    if (kind == 0x00) engine._exports[name] = index;
  }
}

void _parseCodes(WasmEngine engine, _Reader reader) {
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
    engine._codes.add(_Code(locals, instructions));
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

void _matchControl(List<_Instruction> instructions) {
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
