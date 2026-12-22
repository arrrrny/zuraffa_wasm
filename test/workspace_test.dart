// The workspace smoke test: `zci workspace all` runs `dart test` in every
// package, the workspace root included, so the root owns the one check that
// the federated family is fully listed and in lockstep.
import 'dart:io';

import 'package:test/test.dart';

void main() {
  final root = Directory.current;

  Set<String> workspaceMembers() {
    final pubspec = File('${root.path}/pubspec.yaml').readAsStringSync();
    return RegExp(
      r'^\s*-\s*(packages/[A-Za-z0-9_]+)\s*$',
      multiLine: true,
    ).allMatches(pubspec).map((match) => match.group(1)!).toSet();
  }

  Set<String> packagesOnDisk() => Directory('${root.path}/packages')
      .listSync()
      .whereType<Directory>()
      .where((directory) => File('${directory.path}/pubspec.yaml').existsSync())
      .map(
        (directory) =>
            'packages/${directory.path.split(Platform.pathSeparator).last}',
      )
      .toSet();

  test('the workspace lists exactly the federated packages on disk', () {
    final members = workspaceMembers();
    final onDisk = packagesOnDisk();

    expect(onDisk, isNotEmpty);
    expect(members, containsAll(onDisk));
    expect(onDisk, containsAll(members));
  });

  test('every workspace member is in version lockstep', () {
    final versions = <String, String>{};
    for (final member in workspaceMembers()) {
      final pubspec = File('${root.path}/$member/pubspec.yaml')
          .readAsStringSync();
      final version = RegExp(
        r'^version:\s*(\S+)',
        multiLine: true,
      ).firstMatch(pubspec)?.group(1);
      expect(version, isNotNull, reason: member);
      versions[member] = version!;
    }
    expect(versions.values.toSet(), hasLength(1), reason: '$versions');
  });
}
