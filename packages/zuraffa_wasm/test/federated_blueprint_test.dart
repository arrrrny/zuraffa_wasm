// The release guard for the federated blueprint (ZFA019): the app-facing
// package's endorsement policy (no unbacked default_package endorsements to
// the pure-Dart siblings), the kernel-only platform interface, family
// lockstep, module teardown and the hardened launch CI are pinned here so a
// release cannot regress them.
import 'dart:io';

import 'package:test/test.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm/zuraffa_wasm.dart';
import 'package:zuraffa_wasm_android/zuraffa_wasm_android.dart';
import 'package:zuraffa_wasm_ios/zuraffa_wasm_ios.dart';
import 'package:zuraffa_wasm_macos/zuraffa_wasm_macos.dart';
import 'package:zuraffa_wasm_platform_interface/testing.dart';

/// The workspace root: the pubspec declaring the pub workspace.
Directory workspaceRoot() {
  var directory = Directory.current;
  while (true) {
    final pubspec = File('${directory.path}/pubspec.yaml');
    if (pubspec.existsSync() &&
        pubspec.readAsStringSync().contains('workspace:')) {
      return directory;
    }
    final parent = directory.parent;
    if (parent.path == directory.path) {
      throw StateError('no workspace root above ${Directory.current.path}');
    }
    directory = parent;
  }
}

void main() {
  final root = workspaceRoot();
  final app = Directory('${root.path}/packages/zuraffa_wasm');
  final platformInterface = Directory(
    '${root.path}/packages/zuraffa_wasm_platform_interface',
  );

  group('federated blueprint', () {
    test('the app-facing package does not endorse pure-Dart siblings as default plugins', () {
      final pubspec = File('${app.path}/pubspec.yaml').readAsStringSync();

      // The android/ios/macos siblings are pure-Dart ports over an injected
      // channel, not Flutter plugins, so a default_package endorsement of them
      // is unbacked and makes `flutter test` emit missing-default-plugin
      // warnings (issue #32). They must not be endorsed as default plugins.
      for (final platform in const ['android', 'ios', 'macos']) {
        expect(
          pubspec,
          isNot(contains('default_package: zuraffa_wasm_$platform')),
          reason:
              '$platform sibling is pure-Dart, not a plugin; do not '
              'endorse it via default_package (issue #32)',
        );
      }
    });

    test('every endorsed implementation installs its adapter', () {
      addTearDown(ZuraffaWasmPlatform.resetForTesting);

      AndroidWasmPort.registerWith(
        channel: AndroidWasmChannel(invoke: (_, _) async => const {}),
      );
      expect(ZuraffaWasmPlatform.instance, isA<AndroidWasmPort>());

      IosWasmPort.registerWith(
        channel: IosWasmChannel(invoke: (_, _) async => const {}),
      );
      expect(ZuraffaWasmPlatform.instance, isA<IosWasmPort>());

      MacosWasmPort.registerWith(
        channel: MacosWasmChannel(invoke: (_, _) async => const {}),
      );
      expect(ZuraffaWasmPlatform.instance, isA<MacosWasmPort>());
    });

    test('the platform interface is kernel-only and token-verified', () {
      final pubspec = File('${platformInterface.path}/pubspec.yaml')
          .readAsStringSync();
      final source = Directory('${platformInterface.path}/lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .map((file) => file.readAsStringSync())
          .join('\n');

      expect(pubspec, contains('name: zuraffa_wasm_platform_interface'));
      expect(pubspec, contains('zuraffa_core:'));
      expect(pubspec, isNot(contains('plugin_platform_interface')));
      expect(source, contains('ZfaPlatformPort'));
    });

    test('every workspace member is in version lockstep', () {
      final members = Directory('${root.path}/packages')
          .listSync()
          .whereType<Directory>()
          .map((directory) => File('${directory.path}/pubspec.yaml'))
          .where((pubspec) => pubspec.existsSync())
          .toList();
      expect(members, isNotEmpty);

      final versions = <String, String>{};
      for (final pubspec in members) {
        final match = RegExp(
          r'^version:\s*(\S+)',
          multiLine: true,
        ).firstMatch(pubspec.readAsStringSync());
        expect(match, isNotNull, reason: '${pubspec.path} declares no version');
        versions[pubspec.path] = match!.group(1)!;
      }

      expect(versions.values.toSet(), hasLength(1), reason: '$versions');
    });

    test(
      'the module stop() releases the platform through the registry',
      () async {
        final platform = FakeZuraffaWasmPlatform();
        ZuraffaWasmPlatform.instance = platform;
        addTearDown(ZuraffaWasmPlatform.resetForTesting);

        final module = WasmModule();
        final started = await module.start(ZfaContext.root());
        expect(started.isOk, isTrue);

        await module.stop();

        expect(platform.disposeCount, 1);
        expect(ZuraffaWasmPlatform.instance, isNot(same(platform)));
      },
    );

    test('the launch CI is the pinned reusable callers plus a local gate', () {
      final ci = File('${root.path}/.github/workflows/ci.yml');
      final mutation = File('${root.path}/.github/workflows/mutation.yml');
      final localCi = File('${root.path}/scripts/local_ci.sh');

      expect(ci.existsSync(), isTrue);
      expect(mutation.existsSync(), isTrue);
      expect(localCi.existsSync(), isTrue);

      final ciText = ci.readAsStringSync();
      expect(ciText, contains('permissions:'));
      expect(ciText, contains('contents: read'));
      expect(
        ciText,
        contains(
          'arrrrny/zuraffa_ci/.github/workflows/'
          'reusable-federated-plugin.yml@',
        ),
      );
      expect(
        RegExp(r'uses:\s*([^\s#]+)')
            .allMatches(ciText)
            .map((match) => match.group(1)!)
            .where((action) => !RegExp(r'@[0-9a-f]{40}$').hasMatch(action)),
        isEmpty,
        reason: 'every action must be SHA-pinned',
      );

      final mutationText = mutation.readAsStringSync();
      expect(
        mutationText,
        matches(
          RegExp(
            r'arrrrny/zuraffa_mutation_gate/\.github/workflows/'
            r'reusable-mutation\.yml@[0-9a-f]{40}$',
            multiLine: true,
          ),
        ),
      );
      expect(mutationText, contains('mode: diff'));
      expect(mutationText, contains('auto-scope: true'));
      expect(mutationText, contains('auto-workspace: true'));
    });

    test('every CI job that resolves the workspace sets Flutter up', () {
      final ciText = File('${root.path}/.github/workflows/ci.yml')
          .readAsStringSync();

      // A workspace member declares a Flutter SDK floor for its plugin
      // manifest, so pub refuses a Dart-only SDK: "Because
      // zuraffa_wasm_platform_interface requires the Flutter SDK, version
      // solving failed." Every job running `dart pub get` must set Flutter up
      // first (the federated reusable caller does so at its pinned revision).
      for (final job in const ['proof', 'coverage']) {
        final start = ciText.indexOf('\n  $job:');
        expect(start, isNot(-1), reason: 'ci.yml has no $job job');
        final end = ciText.indexOf(RegExp(r'\n  [a-z][a-z-]*:'), start + 1);
        final block = ciText.substring(start, end == -1 ? null : end);
        final flutterSetup = block.indexOf('subosito/flutter-action@');
        final resolve = block.indexOf('dart pub get');
        expect(flutterSetup, isNot(-1), reason: job);
        expect(resolve, isNot(-1), reason: job);
        expect(
          flutterSetup,
          lessThan(resolve),
          reason: '$job resolves before Flutter is set up',
        );
        expect(block, isNot(contains('dart-lang/setup-dart')), reason: job);
      }
    });

    test('the Flutter SDK floors are coherent with the Dart floor', () {
      // Flutter 3.41 ships Dart 3.11, which cannot satisfy the workspace's
      // Dart ^3.14.0 floor (zuraffa_core's own floor), so the app-facing
      // package's Flutter floor must be a release that ships Dart >=3.14:
      // Flutter >=3.50.
      final appPubspec = File('${app.path}/pubspec.yaml').readAsStringSync();
      final flutterFloor = RegExp(r'flutter:\s*"[>=^]*([0-9]+)\.([0-9]+)\.')
          .firstMatch(appPubspec);
      expect(
        flutterFloor,
        isNotNull,
        reason: 'the plugin manifest needs a Flutter SDK floor to publish',
      );
      final major = int.parse(flutterFloor!.group(1)!);
      final minor = int.parse(flutterFloor.group(2)!);
      expect(
        major > 3 || (major == 3 && minor >= 50),
        isTrue,
        reason: 'Flutter $major.$minor ships Dart older than ^3.14.0',
      );

      // The platform interface is kernel-only pure Dart: it declares no
      // Flutter SDK requirement.
      final interfacePubspec = File('${platformInterface.path}/pubspec.yaml')
          .readAsStringSync();
      expect(interfacePubspec, isNot(contains('flutter:')));
    });

    test('every @Zorphy archetype has its committed generated part', () {
      final declarations = Directory('${app.path}/lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))
          .where((file) => file.readAsStringSync().contains('@Zorphy'))
          .toList();
      expect(declarations, isNotEmpty);

      for (final declaration in declarations) {
        final source = declaration.readAsStringSync();
        final part = RegExp(r"part\s+'([^']+\.zorphy\.dart)'")
            .firstMatch(source);
        expect(part, isNotNull, reason: declaration.path);
        final generated = File('${declaration.parent.path}/${part!.group(1)}');
        expect(
          generated.existsSync(),
          isTrue,
          reason: '${declaration.path} has no generated part',
        );
      }
    });
  });
}
