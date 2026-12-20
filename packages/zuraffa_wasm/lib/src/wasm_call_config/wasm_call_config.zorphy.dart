// dart format width=80
part of 'wasm_call_config.dart';

// ignore_for_file: type=lint
final class WasmCallConfig
    implements ZorphyValueBase, ZorphyBoundedWireEncodable {
  WasmCallConfig.fromTrusted({
    required this.moduleId,
    required this.export,
    required List<Object?> args,
  }) : args = List<Object?>.unmodifiable(args);

  final String moduleId;

  final String export;

  final List<Object?> args;

  static const WasmCallConfigLenses lenses = WasmCallConfigLenses();

  static const ZorphyValueDescriptor<WasmCallConfig> descriptor =
      _WasmCallConfigDescriptor._();

  static const String moduleIdPointer = '/moduleId';

  static const String exportPointer = '/export';

  static const String argsPointer = '/args';

  WasmCallConfigCopyWith get copyWith => _WasmCallConfigCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WasmCallConfig &&
        this.moduleId == other.moduleId &&
        this.export == other.export &&
        ZorphyCollections.equals(this.args, other.args);
  }

  @override
  int get hashCode =>
      Object.hashAll([moduleId, export, ZorphyCollections.hash(args)]);

  @override
  String toString() =>
      'WasmCallConfig(moduleId: ${moduleId}, export: ${export}, args: ${args})';

  static ZorphyBoundaryResult<WasmCallConfig> fromWire(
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
      return BoundaryErr<WasmCallConfig>(
        targetType: 'WasmCallConfig',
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
        if (!<String>{'moduleId', 'export', 'args'}.contains(key)) {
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
    final Object? raw_moduleId = rawMap['moduleId'];
    final String? _moduleId = _boundaryAs<String>(
      raw_moduleId,
      moduleIdPointer,
      violations,
    );
    final Object? raw_export = rawMap['export'];
    final String? _export = _boundaryAs<String>(
      raw_export,
      exportPointer,
      violations,
    );
    final Object? raw_args = rawMap['args'];
    List<Object?>? _args;
    final list_args = _boundaryList(raw_args, argsPointer, violations);
    if (list_args != null) {
      final decoded_args = <Object?>[];
      for (var i = 0; i < list_args.length; i++) {
        final path_args = argsPointer + '[$i]';
        if (list_args[i] == null) {
          decoded_args.add(null);
        } else {
          final element_args = _boundaryAs<Object?>(
            list_args[i],
            path_args,
            violations,
          );
          if (element_args != null) {
            decoded_args.add(element_args);
          }
        }
      }
      _args = decoded_args;
    }
    if (violations.isNotEmpty) {
      return BoundaryErr<WasmCallConfig>(
        targetType: 'WasmCallConfig',
        violations: violations,
      );
    }
    return BoundaryOk<WasmCallConfig>(
      WasmCallConfig.fromTrusted(
        moduleId: _moduleId!,
        export: _export!,
        args: _args!,
      ),
    );
  }

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding WasmCallConfig',
      );
    }
    final map = <String, Object?>{};
    map['moduleId'] = this.moduleId;
    map['export'] = this.export;
    map['args'] = this.args;
    return map;
  }

  static ZorphyBoundaryResult<WasmCallConfig> fromJson(
    Map<String, dynamic> json,
  ) {
    return WasmCallConfig.fromWire(json);
  }

  Map<String, dynamic> toJson() {
    return toWire();
  }

  /// Resolves a JSON Pointer into a [ZorphyLens] over [WasmCallConfig].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<WasmCallConfig, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      moduleIdPointer => ZorphyLens<WasmCallConfig, Object?>(
        path: moduleIdPointer,
        get: (root) => root.moduleId,
        set: (root, value) => root.copyWith(moduleId: value as String),
      ),
      exportPointer => ZorphyLens<WasmCallConfig, Object?>(
        path: exportPointer,
        get: (root) => root.export,
        set: (root, value) => root.copyWith(export: value as String),
      ),
      argsPointer => ZorphyLens<WasmCallConfig, Object?>(
        path: argsPointer,
        get: (root) => root.args,
        set: (root, value) => root.copyWith(args: value as List<Object?>),
      ),
      _ => null,
    };
  }
}

abstract interface class WasmCallConfigCopyWith {
  WasmCallConfig call({String? moduleId, String? export, List<Object?>? args});
}

final class _WasmCallConfigCopyWith implements WasmCallConfigCopyWith {
  const _WasmCallConfigCopyWith(this._value);

  final WasmCallConfig _value;

  @override
  WasmCallConfig call({Object? moduleId, Object? export, Object? args}) {
    _value;
    return WasmCallConfig.fromTrusted(
      moduleId: moduleId == null ? _value.moduleId : moduleId as String,
      export: export == null ? _value.export : export as String,
      args: args == null ? _value.args : args as List<Object?>,
    );
  }
}

class WasmCallConfigMockData {
  WasmCallConfigMockData._();

  static WasmCallConfig single({int seed = 0, int depth = 0}) {
    return WasmCallConfig.fromTrusted(
      moduleId: 'moduleid-${seed}',
      export: 'export-${seed}',
      args: [],
    );
  }

  static WasmCallConfig? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<WasmCallConfig> list({int count = 10}) {
    return List<WasmCallConfig>.generate(count, (index) => single(seed: index));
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

List<Object?>? _boundaryList(
  Object? value,
  String path,
  List<FieldViolation> violations,
) {
  if (value is List<Object?>) {
    return value;
  }
  if (value is List) {
    return List<Object?>.of(value);
  }
  violations.add(
    FieldViolation(
      path: path,
      expected: 'List<Object?>',
      actual: _boundaryDescribe(value),
    ),
  );
  return null;
}

/// Typed lenses over [WasmCallConfig] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `WasmCallConfig.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class WasmCallConfigLenses {
  const WasmCallConfigLenses();

  ZorphyLens<WasmCallConfig, String> get moduleId =>
      const ZorphyLens<WasmCallConfig, String>(
        path: WasmCallConfig.moduleIdPointer,
        get: _getModuleId,
        set: _setModuleId,
      );

  static String _getModuleId(WasmCallConfig root) => root.moduleId;

  static WasmCallConfig _setModuleId(WasmCallConfig root, String value) =>
      root.copyWith(moduleId: value);

  ZorphyLens<WasmCallConfig, String> get export =>
      const ZorphyLens<WasmCallConfig, String>(
        path: WasmCallConfig.exportPointer,
        get: _getExport,
        set: _setExport,
      );

  static String _getExport(WasmCallConfig root) => root.export;

  static WasmCallConfig _setExport(WasmCallConfig root, String value) =>
      root.copyWith(export: value);

  ZorphyLens<WasmCallConfig, List<Object?>> get args =>
      const ZorphyLens<WasmCallConfig, List<Object?>>(
        path: WasmCallConfig.argsPointer,
        get: _getArgs,
        set: _setArgs,
      );

  static List<Object?> _getArgs(WasmCallConfig root) => root.args;

  static WasmCallConfig _setArgs(WasmCallConfig root, List<Object?> value) =>
      root.copyWith(args: value);
}

/// Typed field descriptors over [WasmCallConfig] — one
/// `ZorphyField` per payload field, inherited fields
/// included (issue #247).
///
/// Query with the predicate methods, sort with `asc` /
/// `desc`, resolve wire pointers through
/// `WasmCallConfigFields.all`.
abstract final class WasmCallConfigFields {
  static const ZorphyField<WasmCallConfig, String> moduleId =
      ZorphyField<WasmCallConfig, String>(
        name: 'moduleId',
        jsonKey: 'moduleId',
        pointer: WasmCallConfig.moduleIdPointer,
        get: _getModuleId,
        set: _setModuleId,
      );

  static const ZorphyField<WasmCallConfig, String> export =
      ZorphyField<WasmCallConfig, String>(
        name: 'export',
        jsonKey: 'export',
        pointer: WasmCallConfig.exportPointer,
        get: _getExport,
        set: _setExport,
      );

  static const ZorphyField<WasmCallConfig, List<Object?>> args =
      ZorphyField<WasmCallConfig, List<Object?>>(
        name: 'args',
        jsonKey: 'args',
        pointer: WasmCallConfig.argsPointer,
        get: _getArgs,
        set: _setArgs,
      );

  static final List<ZorphyField<WasmCallConfig, Object?>> all =
      List.unmodifiable([moduleId.asObject, export.asObject, args.asObject]);

  static String _getModuleId(WasmCallConfig root) => root.moduleId;

  static WasmCallConfig _setModuleId(WasmCallConfig root, String value) =>
      root.copyWith(moduleId: value);

  static String _getExport(WasmCallConfig root) => root.export;

  static WasmCallConfig _setExport(WasmCallConfig root, String value) =>
      root.copyWith(export: value);

  static List<Object?> _getArgs(WasmCallConfig root) => root.args;

  static WasmCallConfig _setArgs(WasmCallConfig root, List<Object?> value) =>
      root.copyWith(args: value);
}

/// The reflection-free value descriptor for [WasmCallConfig] (arrrrny/zorphy#1167).
final class _WasmCallConfigDescriptor
    implements ZorphyValueDescriptor<WasmCallConfig> {
  const _WasmCallConfigDescriptor._();

  String get typeName {
    return 'WasmCallConfig';
  }

  List<Field<WasmCallConfig, Object?>> get fields {
    return [
      Field<WasmCallConfig, Object?>(
        'moduleId',
        (entity) => entity.moduleId,
        (entity, value) => entity.copyWith(moduleId: value as String),
      ),
      Field<WasmCallConfig, Object?>(
        'export',
        (entity) => entity.export,
        (entity, value) => entity.copyWith(export: value as String),
      ),
      Field<WasmCallConfig, Object?>(
        'args',
        (entity) => entity.args,
        (entity, value) => entity.copyWith(args: value as List<Object?>),
      ),
    ];
  }

  Map<String, Object?> toWire(WasmCallConfig entity) {
    return entity.toWire();
  }

  ZorphyBoundaryResult<WasmCallConfig> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
  }) {
    return WasmCallConfig.fromWire(raw, mode: mode);
  }

  Field<WasmCallConfig, Object?>? fieldByPath(String jsonPointer) {
    final name = jsonPointer.startsWith('/')
        ? jsonPointer.substring(1)
        : jsonPointer;
    for (final field in fields) {
      if (field.name == name) return field;
    }
    return null;
  }
}
