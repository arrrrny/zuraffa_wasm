# zuraffa_wasm_android

Android adapter for the [zuraffa_wasm](https://github.com/arrrrny/zuraffa_wasm) federated monorepo:
the Wasm port over an injected platform channel, with the shared
envelope machinery from `zuraffa_wasm_platform_interface` and a typed failure taxonomy
as pure data.

The channel transport is injected — no Flutter plugin boilerplate, no
native code in this repo. The consuming app (or a native shell) supplies
the `ChannelInvoke` seam:

```dart
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm/zuraffa_wasm.dart';
import 'package:zuraffa_wasm_android/zuraffa_wasm_android.dart';

void main() {
  final context = ZfaContext.root();
  final port = AndroidWasmPort(
    channel: AndroidWasmChannel(
      invoke: (method, args) => nativeBridge.call(method, args),
    ),
  );
  final module = WasmModule(port: port);
  // await module.start(context);
}
```

The port and channel are constructor-injected; without a wired port the
module surfaces the typed `port_not_wired` failure instead of hanging.

## Develop

```bash
dart pub get
dart test
```
