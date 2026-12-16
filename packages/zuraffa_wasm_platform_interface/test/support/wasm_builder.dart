// Minimal WASM binary builder for the runtime tests: just enough of the
// binary format (type/function/export/code sections, numeric instructions)
// to assemble the modules the tests execute.
import 'dart:typed_data';

/// The WASM value types the test modules use.
abstract final class WasmType {
  static const int i32 = 0x7F;
  static const int i64 = 0x7E;
  static const int f32 = 0x7D;
  static const int f64 = 0x7C;
  static const int empty = 0x40;
}

/// One function of a test module.
class WasmFunction {
  WasmFunction({
    required this.params,
    required this.results,
    required this.body,
    this.export,
    this.localGroups = const [],
  });

  final List<int> params;
  final List<int> results;

  /// The instruction bytes, without the trailing `end`.
  final List<int> body;
  final String? export;

  /// `(count, type)` local declarations.
  final List<(int, int)> localGroups;
}

/// Assembles a WASM binary from [functions].
class WasmModuleBuilder {
  final List<WasmFunction> functions = [];

  void addFunction(WasmFunction function) => functions.add(function);

  Uint8List build() {
    final types = <String, int>{};
    final typeEntries = <(List<int>, List<int>)>[];
    final functionTypeIndices = <int>[];
    for (final function in functions) {
      final key = '${function.params}:${function.results}';
      final index = types.putIfAbsent(key, () {
        typeEntries.add((function.params, function.results));
        return typeEntries.length - 1;
      });
      functionTypeIndices.add(index);
    }

    final sections = <List<int>>[];
    // Type section (1).
    final typeBytes = <int>[...uleb128(typeEntries.length)];
    for (final (params, results) in typeEntries) {
      typeBytes
        ..add(0x60)
        ..addAll(_vec(params))
        ..addAll(_vec(results));
    }
    sections.add([1, ..._size(typeBytes), ...typeBytes]);

    // Function section (3).
    final functionBytes = <int>[
      ...uleb128(functionTypeIndices.length),
      for (final index in functionTypeIndices) ...uleb128(index),
    ];
    sections.add([3, ..._size(functionBytes), ...functionBytes]);

    // Export section (7).
    final exports = [
      for (var i = 0; i < functions.length; i++)
        if (functions[i].export != null) (functions[i].export!, i),
    ];
    final exportBytes = <int>[...uleb128(exports.length)];
    for (final (name, index) in exports) {
      final encoded = name.codeUnits;
      exportBytes
        ..addAll(_vec(encoded))
        ..add(0x00)
        ..addAll(uleb128(index));
    }
    sections.add([7, ..._size(exportBytes), ...exportBytes]);

    // Code section (10).
    final codeBytes = <int>[...uleb128(functions.length)];
    for (final function in functions) {
      final locals = <int>[
        ...uleb128(function.localGroups.length),
        for (final (count, type) in function.localGroups) ...[
          ...uleb128(count),
          type,
        ],
      ];
      final expression = [...locals, ...function.body, 0x0B];
      codeBytes
        ..addAll(_size(expression))
        ..addAll(expression);
    }
    sections.add([10, ..._size(codeBytes), ...codeBytes]);

    return Uint8List.fromList([
      0x00, 0x61, 0x73, 0x6D, // \0asm
      0x01, 0x00, 0x00, 0x00, // version 1
      for (final section in sections) ...section,
    ]);
  }

  static List<int> _vec(List<int> values) => [
    ...uleb128(values.length),
    ...values,
  ];

  static List<int> _size(List<int> payload) => uleb128(payload.length);
}

/// Unsigned LEB128, the general form (sections longer than 127 bytes).
List<int> uleb128(int value) {
  final out = <int>[];
  var remaining = value;
  do {
    var byte = remaining & 0x7F;
    remaining >>= 7;
    if (remaining != 0) byte |= 0x80;
    out.add(byte);
  } while (remaining != 0);
  return out;
}

/// Signed LEB128 for the i32/i64 const immediates.
List<int> sleb128(int value) {
  final out = <int>[];
  var remaining = value;
  var more = true;
  while (more) {
    var byte = remaining & 0x7F;
    remaining >>= 7;
    final signBit = byte & 0x40;
    if ((remaining == 0 && signBit == 0) || (remaining == -1 && signBit != 0)) {
      more = false;
    } else {
      byte |= 0x80;
    }
    out.add(byte);
  }
  return out;
}
