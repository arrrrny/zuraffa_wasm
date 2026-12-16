# zuraffa_wasm

WebAssembly for the Zuraffa ecosystem: a pure-Dart port over an injected platform channel with federated android, ios, and macos adapters.

Part of the [zuraffa_wasm](https://github.com/arrrrny/zuraffa_wasm) federated monorepo, built on the
[zuraffa_core](https://pub.dev/packages/zuraffa_core) v8 kernel.

## Use

```dart
final context = ZfaContext.root();

// The adapter package for the running platform supplies the port.
final module = WasmModule(port: myPlatformPort);
await module.start(context);

final service = module.service!;
final compiled = await service.compile(
    id: 'demo', bytes: moduleBytes, context: context);
final results = await service.call(
    id: 'demo', export: 'run', args: [WasmI32(1)], context: context);
await service.unload(id: 'demo', context: context);

await module.stop();
```

`WasmModule` is a `ZfaModule`: it is a descriptor, not a service locator.
The port is constructor-injected by the app composition; when it is omitted,
`start` falls back to `ZuraffaWasmPlatform.instance` — the isolate-isolated
pure-Dart runtime by default, so every host executes real WASM. OS adapters
are registered by the app (inject the adapter's port, or call its
`registerWith(channel: …)` itself): there is no OS auto-selection, because a
native channel can only come from the app.

## Develop

```bash
dart pub get
dart test
```
