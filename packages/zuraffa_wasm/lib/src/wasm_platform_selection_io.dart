import 'dart:io';

import 'package:zuraffa_wasm_android/zuraffa_wasm_android.dart';
import 'package:zuraffa_wasm_ios/zuraffa_wasm_ios.dart';
import 'package:zuraffa_wasm_macos/zuraffa_wasm_macos.dart';

/// Registers the adapter of the running native OS.
///
/// Each adapter only installs itself when a native channel was injected; on a
/// pure-Dart host the default isolate implementation stays installed.
void registerWasmPlatformImpl() {
  if (Platform.isAndroid) {
    AndroidWasmPort.registerWith();
    return;
  }
  if (Platform.isIOS) {
    IosWasmPort.registerWith();
    return;
  }
  if (Platform.isMacOS) {
    MacosWasmPort.registerWith();
  }
}
