// dart format width=80
part of 'wasm_compiled_module.dart';

// ignore_for_file: type=lint
final class WasmCompiledModule
    implements ZorphyValueBase, ZorphyBoundedWireEncodable {
  const WasmCompiledModule.fromTrusted({
    required this.id,
    required this.byteLength,
  });

  final String id;

  final int byteLength;

  static const WasmCompiledModuleLenses lenses = WasmCompiledModuleLenses();

  static const ZorphyValueDescriptor<WasmCompiledModule> descriptor =
      _WasmCompiledModuleDescriptor._();

  static const String idPointer = '/id';

  static const String byteLengthPointer = '/byteLength';

  WasmCompiledModuleCopyWith get copyWith => _WasmCompiledModuleCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WasmCompiledModule &&
        this.id == other.id &&
        this.byteLength == other.byteLength;
  }

  @override
  int get hashCode => Object.hashAll([id, byteLength]);

  @override
  String toString() =>
      'WasmCompiledModule(id: ${id}, byteLength: ${byteLength})';

  static ZorphyBoundaryResult<WasmCompiledModule> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
    int depth = 0,
    int maxDepth = 64,
  }) {
    final violations = <FieldViolation>[];
    var rawMap = raw;
    final persistedVersion = rawMap['schemaVersion'] ?? 1;
    if (persistedVersion is! int) {
      violations.add(
        FieldViolation(
          path: '/schemaVersion',
          expected: 'int',
          actual: _boundaryDescribe(persistedVersion),
        ),
      );
    } else if (persistedVersion > 1) {
      violations.add(
        FieldViolation(
          path: '/schemaVersion',
          expected: 'int <= 1',
          actual: _boundaryDescribe(persistedVersion),
        ),
      );
    } else if (persistedVersion < 1) {
      rawMap = rawMap;
    }
    if (rawMap.containsKey('schemaVersion')) {
      rawMap = Map<String, Object?>.of(rawMap)..remove('schemaVersion');
    }
    if (depth > maxDepth) {
      return BoundaryErr<WasmCompiledModule>(
        targetType: 'WasmCompiledModule',
        violations: <FieldViolation>[
          FieldViolation(
            path: '',
            expected: 'depth <= $maxDepth',
            actual: 'depth $depth',
            code: 'max_depth_exceeded',
          ),
        ],
      );
    }
    if (mode == ZorphyWireMode.strict) {
      for (final key in rawMap.keys) {
        if (!<String>{'id', 'byteLength'}.contains(key)) {
          violations.add(
            FieldViolation(
              path: '/${ZorphyPatchWire.pointerToken(key)}',
              expected: 'a declared field',
              actual: 'unknown key',
              code: 'unknown_field',
            ),
          );
        }
      }
    }
    final Object? raw_id = rawMap['id'];
    final String? _id = _boundaryAs<String>(raw_id, idPointer, violations);
    final Object? raw_byteLength = rawMap['byteLength'];
    final int? _byteLength = _boundaryAs<int>(
      raw_byteLength,
      byteLengthPointer,
      violations,
    );
    if (violations.isNotEmpty) {
      return BoundaryErr<WasmCompiledModule>(
        targetType: 'WasmCompiledModule',
        violations: violations,
      );
    }
    return BoundaryOk<WasmCompiledModule>(
      WasmCompiledModule.fromTrusted(id: _id!, byteLength: _byteLength!),
    );
  }

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding WasmCompiledModule',
      );
    }
    final map = <String, Object?>{};
    map['id'] = this.id;
    map['byteLength'] = this.byteLength;
    return map;
  }

  static ZorphyBoundaryResult<WasmCompiledModule> fromJson(
    Map<String, dynamic> json,
  ) {
    return WasmCompiledModule.fromWire(json);
  }

  Map<String, dynamic> toJson() {
    return toWire();
  }

  /// Resolves a JSON Pointer into a [ZorphyLens] over [WasmCompiledModule].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<WasmCompiledModule, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      idPointer => ZorphyLens<WasmCompiledModule, Object?>(
        path: idPointer,
        get: (root) => root.id,
        set: (root, value) => root.copyWith(id: value as String),
      ),
      byteLengthPointer => ZorphyLens<WasmCompiledModule, Object?>(
        path: byteLengthPointer,
        get: (root) => root.byteLength,
        set: (root, value) => root.copyWith(byteLength: value as int),
      ),
      _ => null,
    };
  }
}

abstract interface class WasmCompiledModuleCopyWith {
  WasmCompiledModule call({String? id, int? byteLength});
}

final class _WasmCompiledModuleCopyWith implements WasmCompiledModuleCopyWith {
  const _WasmCompiledModuleCopyWith(this._value);

  final WasmCompiledModule _value;

  @override
  WasmCompiledModule call({Object? id, Object? byteLength}) {
    _value;
    return WasmCompiledModule.fromTrusted(
      id: id == null ? _value.id : id as String,
      byteLength: byteLength == null ? _value.byteLength : byteLength as int,
    );
  }
}

class WasmCompiledModuleMockData {
  WasmCompiledModuleMockData._();

  static WasmCompiledModule single({int seed = 0, int depth = 0}) {
    return WasmCompiledModule.fromTrusted(
      id: 'id-${seed}',
      byteLength: seed % 97 + 566,
    );
  }

  static WasmCompiledModule? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<WasmCompiledModule> list({int count = 10}) {
    return List<WasmCompiledModule>.generate(
      count,
      (index) => single(seed: index),
    );
  }
}

String _boundaryDescribe(Object? value) {
  if (value == null) {
    return 'null';
  }
  final text = value.toString();
  final clipped = text.length > 60 ? '${text.substring(0, 60)}…' : text;
  return '${value.runtimeType} ("$clipped")';
}

T? _boundaryAs<T>(Object? value, String path, List<FieldViolation> violations) {
  if (value is T) {
    return value;
  }
  violations.add(
    FieldViolation(
      path: path,
      expected: '$T',
      actual: _boundaryDescribe(value),
    ),
  );
  return null;
}

/// Typed lenses over [WasmCompiledModule] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `WasmCompiledModule.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class WasmCompiledModuleLenses {
  const WasmCompiledModuleLenses();

  ZorphyLens<WasmCompiledModule, String> get id =>
      const ZorphyLens<WasmCompiledModule, String>(
        path: WasmCompiledModule.idPointer,
        get: _getId,
        set: _setId,
      );

  static String _getId(WasmCompiledModule root) => root.id;

  static WasmCompiledModule _setId(WasmCompiledModule root, String value) =>
      root.copyWith(id: value);

  ZorphyLens<WasmCompiledModule, int> get byteLength =>
      const ZorphyLens<WasmCompiledModule, int>(
        path: WasmCompiledModule.byteLengthPointer,
        get: _getByteLength,
        set: _setByteLength,
      );

  static int _getByteLength(WasmCompiledModule root) => root.byteLength;

  static WasmCompiledModule _setByteLength(
    WasmCompiledModule root,
    int value,
  ) => root.copyWith(byteLength: value);
}

/// Typed field descriptors over [WasmCompiledModule] — one
/// `ZorphyField` per payload field, inherited fields
/// included (issue #247).
///
/// Query with the predicate methods, sort with `asc` /
/// `desc`, resolve wire pointers through
/// `WasmCompiledModuleFields.all`.
abstract final class WasmCompiledModuleFields {
  static const ZorphyField<WasmCompiledModule, String> id =
      ZorphyField<WasmCompiledModule, String>(
        name: 'id',
        jsonKey: 'id',
        pointer: WasmCompiledModule.idPointer,
        get: _getId,
        set: _setId,
      );

  static const ZorphyField<WasmCompiledModule, int> byteLength =
      ZorphyField<WasmCompiledModule, int>(
        name: 'byteLength',
        jsonKey: 'byteLength',
        pointer: WasmCompiledModule.byteLengthPointer,
        get: _getByteLength,
        set: _setByteLength,
      );

  static final List<ZorphyField<WasmCompiledModule, Object?>> all =
      List.unmodifiable([id.asObject, byteLength.asObject]);

  static String _getId(WasmCompiledModule root) => root.id;

  static WasmCompiledModule _setId(WasmCompiledModule root, String value) =>
      root.copyWith(id: value);

  static int _getByteLength(WasmCompiledModule root) => root.byteLength;

  static WasmCompiledModule _setByteLength(
    WasmCompiledModule root,
    int value,
  ) => root.copyWith(byteLength: value);
}

/// The reflection-free value descriptor for [WasmCompiledModule] (arrrrny/zorphy#1167).
final class _WasmCompiledModuleDescriptor
    implements ZorphyValueDescriptor<WasmCompiledModule> {
  const _WasmCompiledModuleDescriptor._();

  String get typeName {
    return 'WasmCompiledModule';
  }

  List<Field<WasmCompiledModule, Object?>> get fields {
    return [
      Field<WasmCompiledModule, Object?>(
        'id',
        (entity) => entity.id,
        (entity, value) => entity.copyWith(id: value as String),
      ),
      Field<WasmCompiledModule, Object?>(
        'byteLength',
        (entity) => entity.byteLength,
        (entity, value) => entity.copyWith(byteLength: value as int),
      ),
    ];
  }

  Map<String, Object?> toWire(WasmCompiledModule entity) {
    return entity.toWire();
  }

  ZorphyBoundaryResult<WasmCompiledModule> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
  }) {
    return WasmCompiledModule.fromWire(raw, mode: mode);
  }

  Field<WasmCompiledModule, Object?>? fieldByPath(String jsonPointer) {
    final name = jsonPointer.startsWith('/')
        ? jsonPointer.substring(1)
        : jsonPointer;
    for (final field in fields) {
      if (field.name == name) return field;
    }
    return null;
  }
}
