import 'package:cuthub_mobile/core/theme.dart';
import 'package:cuthub_mobile/features/auth/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AlertaDeErro mostra a mensagem recebida', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: temaCutHub(),
        home: const Scaffold(body: AlertaDeErro('E-mail ou senha incorretos.')),
      ),
    );

    expect(find.text('E-mail ou senha incorretos.'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
  });

  testWidgets('CampoDeSenha alterna entre ocultar e mostrar', (tester) async {
    final controller = TextEditingController(text: 'segredo');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CampoDeSenha(controller: controller, validator: (_) => null)),
      ),
    );

    expect(find.byIcon(Icons.visibility), findsOneWidget);
    await tester.tap(find.byIcon(Icons.visibility));
    await tester.pump();
    expect(find.byIcon(Icons.visibility_off), findsOneWidget);
  });
}
