import 'package:test/test.dart';
import 'package:zuraffa_wasm_platform_interface/testing.dart';

void main() {
  test('the conformance helper proves and disposes a fake', () async {
    final fake = FakeZuraffaWasmPlatform();

    await runZuraffaWasmPlatformConformance(fake);

    // The helper proves dispose() is idempotent by calling it twice.
    expect(fake.disposeCount, 2);
  });
}
