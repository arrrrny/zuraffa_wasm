import 'package:material_ui/material_ui.dart';
import 'package:zuraffa_core/zuraffa_core.dart';
import 'package:zuraffa_wasm/zuraffa_wasm.dart';

void main() {
  runApp(const ZuraffaWasmExampleApp());
}

/// Interactive demo app exercising [WasmModule], [WasmService], and
/// [WasmCallConfig] offline.
class ZuraffaWasmExampleApp extends StatefulWidget {
  const ZuraffaWasmExampleApp({super.key, this.port});

  final WasmPort? port;

  @override
  State<ZuraffaWasmExampleApp> createState() => _ZuraffaWasmExampleAppState();
}

class _ZuraffaWasmExampleAppState extends State<ZuraffaWasmExampleApp> {
  String _status = 'Idle';

  Future<void> _probe() async {
    final module = WasmModule(port: widget.port ?? const UnwiredWasmPort());
    final ctx = ZfaContext.root();
    final started = await module.start(ctx);
    if (started.isErr) {
      setState(() => _status = 'Start failed');
      return;
    }
    final supported = await module.service!.supported(ctx);
    await module.stop();
    setState(() => _status = 'Supported: ${supported.valueOrNull ?? false}');
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('zuraffa_wasm Example')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_status),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _probe,
                child: const Text('Probe WasmPort'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
