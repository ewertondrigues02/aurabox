import 'package:aurabox/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renderiza AuraBox com tema escuro exclusivo', (tester) async {
    await tester.pumpWidget(const AuraBoxApp());

    expect(find.text('AuraBox'), findsOneWidget);
    expect(find.text('Núcleo pronto'), findsOneWidget);
  });
}