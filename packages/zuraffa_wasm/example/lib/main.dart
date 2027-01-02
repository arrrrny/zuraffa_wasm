import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const ZuraffaWasmExampleApp());
}

class ZuraffaWasmExampleApp extends StatelessWidget {
  const ZuraffaWasmExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(body: Center(child: Text('zuraffa_wasm'))),
    );
  }
}
