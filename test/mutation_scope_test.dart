// The mutation gate's diff baseline: the PR sweep promotes every
// auto-discovered file the committed manifest does not list, so a curated
// subset turns every diff into a whole-workspace sweep (issue #11). Keeping
// mutation-scope.xml equal to the auto scope keeps the diff the diff.
import 'dart:io';

import 'package:test/test.dart';

void main() {
  test('mutation-scope.xml lists exactly the auto-discovered scope', () async {
    final gate =
        await Process.run('dart', <String>[
          'run',
          'zuraffa_mutation_gate:zmutation_gate',
          '--auto-scope',
          '--auto-workspace',
          '--list-scope',
        ]).timeout(
          const Duration(minutes: 2),
          onTimeout: () =>
              fail('zmutation_gate --list-scope did not finish in 2m'),
        );
    expect(gate.exitCode, 0, reason: '${gate.stdout}${gate.stderr}');
    // The listing carries the gate's log lines beside one path per file.
    final discovered = (gate.stdout as String)
        .split('\n')
        .map((String line) => line.trim())
        .where((String line) => line.endsWith('.dart'))
        .toSet();
    final listed = RegExp(r'<file>([^<]+)</file>')
        .allMatches(File('mutation-scope.xml').readAsStringSync())
        .map((RegExpMatch match) => match.group(1)!)
        .toSet();
    expect(discovered, isNotEmpty);
    expect(
      listed,
      discovered,
      reason:
          'mutation-scope.xml is the diff baseline: run '
          '`dart run zuraffa_mutation_gate:zmutation_gate sync --workspace`',
    );
  });
}
