import 'package:test/test.dart';

import '../bin/zuraffa_wasm_platform_interface_example.dart' as example;

// Runs the example's self-verifying offline harness from EXAMPLE_PLAN.md §3
// in-process: the bin exits non-zero on the first failed check when run as a
// script, and throws the same failure when [example.main] is awaited here, so
// this test passes only when every REQ assertion holds. Calling the harness
// directly (instead of spawning `dart run bin/...`) keeps the test independent
// of the working directory `dart test` was invoked from.
void main() {
  test(
    'REQ-03..REQ-05 platform interface example self-verifies offline',
    () async {
      await example.main();
    },
  );
}
