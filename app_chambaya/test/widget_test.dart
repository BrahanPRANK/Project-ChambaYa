import 'package:app_chambaya/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders login screen', (tester) async {
    await tester.pumpWidget(const ChambaYaApp());

    expect(find.text('ChambaYa'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
  });
}
