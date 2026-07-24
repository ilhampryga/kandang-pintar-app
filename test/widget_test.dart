import 'package:flutter_test/flutter_test.dart';
import 'package:smart_farm/main.dart';


void main() {
  testWidgets('Kandang Pintar app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const KandangPintarApp());
    expect(find.text('Kandang Pintar'), findsWidgets);
  });
}
