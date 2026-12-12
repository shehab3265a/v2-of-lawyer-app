import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lawyer_office_app/main.dart';

void main() {
  testWidgets('LawyerOfficeApp renders smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const LawyerOfficeApp());
    await tester.pump();
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
