/// Checks every workspace package's `api.txt` golden against the exports its
/// barrel actually declares.
///
/// The golden is the package's public surface, one exported library file per
/// line (comments start with `#`). `--check` compares and exits 1 on drift;
/// without it the script prints the current surface, which is how the golden
/// is refreshed after an intentional API change:
///
/// ```sh
/// dart run tool/api_summary.dart            # print the current surface
/// dart run tool/api_summary.dart --check    # the CI gate
/// ```
library;

import 'dart:io';

/// The workspace members, directory name == package name.
const List<String> _packages = [
  'zuraffa_wasm',
  'zuraffa_wasm_platform_interface',
  'zuraffa_wasm_android',
  'zuraffa_wasm_ios',
  'zuraffa_wasm_macos',
];

/// Matches `export 'src/<file>.dart';` in a barrel.
final RegExp _srcExport = RegExp(r"export\s+'src/([^']+)';");

void main(List<String> args) {
  final check = args.contains('--check');
  var drifted = false;
  for (final package in _packages) {
    final goldenFile = File('packages/$package/api.txt');
    final barrelFile = File('packages/$package/lib/$package.dart');
    if (!goldenFile.existsSync() || !barrelFile.existsSync()) {
      stderr.writeln('api: $package has no api.txt or no barrel');
      drifted = true;
      continue;
    }
    final expected = goldenFile
        .readAsLinesSync()
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty && !line.startsWith('#'))
        .toList();
    final actual = [
      for (final match in _srcExport.allMatches(barrelFile.readAsStringSync()))
        'src/${match.group(1)}',
    ];
    final same =
        expected.length == actual.length &&
        [for (var i = 0; i < expected.length; i++) expected[i] == actual[i]]
            .every((equal) => equal);
    if (same) {
      stdout.writeln('api: $package ok (${actual.length} exports)');
    } else if (!check) {
      stdout.writeln('$package:');
      for (final entry in actual) {
        stdout.writeln('  $entry');
      }
    } else {
      drifted = true;
      stdout.writeln(
        'api: $package drifted\n'
        '  api.txt: $expected\n'
        '  barrel:  $actual',
      );
    }
  }
  if (drifted) {
    stderr.writeln('api: golden drift detected — update api.txt deliberately');
    exitCode = 1;
  }
}
