import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('medlink smoke test', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('MedLink'))),
    );

    expect(find.text('MedLink'), findsOneWidget);
  });
}
