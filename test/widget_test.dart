import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:wasla/controllers/router_controller.dart';
import 'package:wasla/main.dart';

void main() {
  testWidgets('Wasla login screen renders', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => RouterController(),
        child: const WaslaApp(),
      ),
    );

    expect(find.text('وصْلة | Wasla'), findsOneWidget);
  });
}
