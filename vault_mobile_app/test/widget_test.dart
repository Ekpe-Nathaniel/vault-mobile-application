import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';

import 'package:vault_mobile_app/main.dart';

void main() {
  testWidgets('VaultApp renders without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const VaultApp());
    await tester.pumpAndSettle();
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
