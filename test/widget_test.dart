import 'package:aurabox/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renderiza AuraShellPage, navegação e mini-player', (tester) async {
    await tester.pumpWidget(const AuraBoxApp());

    expect(find.text('Biblioteca'), findsAtLeastNWidgets(1));
    expect(find.text('Samba de Verão (Ao Vivo)'), findsAtLeastNWidgets(2));

    await tester.tap(find.text('Armazenamento'));
    await tester.pump();
    expect(find.text('Cota agregada LRU'), findsOneWidget);
  });
}