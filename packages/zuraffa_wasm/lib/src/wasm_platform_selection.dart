import 'wasm_platform_selection_stub.dart'
    if (dart.library.io) 'wasm_platform_selection_io.dart'
    if (dart.library.js_interop) 'wasm_platform_selection_web.dart';

/// Registers the platform adapter for the running OS, if one exists.
///
/// The conditional import picks the implementation at compile time: native
/// hosts get the `dart:io` selection, the web gets the web selection, and a
/// host with neither gets the stub. On a host with no adapter (or an adapter
/// with no injected channel) the default isolate implementation stays
/// installed, so the wasm port always executes.
void registerWasmPlatform() => registerWasmPlatformImpl();
