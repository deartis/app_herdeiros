import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_herdeiros/main.dart';

void main() {
  testWidgets('Primeiro acesso exige código', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.text('Código de acesso'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
  });
}
