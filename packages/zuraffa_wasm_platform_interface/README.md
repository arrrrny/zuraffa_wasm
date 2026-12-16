# zuraffa_wasm_platform_interface

The platform contract of the [zuraffa_wasm](https://github.com/arrrrny/zuraffa_wasm)
federated monorepo:

- `ZuraffaWasmPlatform` — the token-verified contract every implementation
  extends and registers through `registerWith()`;
- `PlatformWasmEnvelope` — the channel envelope with typed-error plumbing,
  timeout policy, and mid-flight `ZfaContext` cancellation;
- `WasmEngine` + `WasmIsolateRuntime` + `IsolateComputePool` — the real WASM
  runtime: a pure-Dart interpreter executed on a spawned isolate through the
  kernel's `ZfaComputePool` seam, killed on cancel or deadline;
- the shared value codecs and the `WasmPort` domain contract.

Adapters bring their own typed taxonomy; the interface never invents one.

Part of the zuraffa_wasm federated monorepo, one Dart pub workspace.

## Develop

```bash
dart pub get
dart test -j 2
```
