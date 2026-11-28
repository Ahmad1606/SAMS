import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sams/main.dart';
import 'package:sams/model/models.dart';
import 'package:sams/controller/app_controller.dart';

void main() {
  testWidgets('Login page shows and each role reaches its home tabs', (tester) async {
    final state = AppController();
    await tester.pumpWidget(ChangeNotifierProvider.value(value: state, child: const SamsApp()));
    expect(find.text('Sign in'), findsOneWidget);

    expect(state.login(UserRole.student, 'CB23001', 'pass123').ok, isTrue);
    await tester.pumpAndSettle();
    expect(find.text('My KPI'), findsWidgets);
    expect(find.text('Compete'), findsWidgets);

    state.logout();
    await tester.pumpAndSettle();
    expect(state.login(UserRole.admin, 'A0001', 'pass123').ok, isTrue);
    await tester.pumpAndSettle();
    expect(find.text('Companies'), findsWidgets);
    expect(find.text('Media'), findsWidgets);
  });
}
