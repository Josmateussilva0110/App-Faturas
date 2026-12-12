import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fatura/core/toast/app_toast.dart';
import 'package:fatura/data/api/api_client.dart';
import 'package:fatura/data/api/auth_storage.dart';
import 'package:fatura/data/api/token_manager.dart';
import 'package:fatura/features/deposit/deposit_screen.dart';
import 'package:fatura/main.dart';

import 'support/fake_api.dart';

/// O aviso flutua no topo, que é onde fica o "voltar" das telas abertas por
/// cima. Esses testes garantem que ele não rouba esse toque.
Future<void> _signIn(WidgetTester tester) async {
  await tester.pumpWidget(const FaturaApp());
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).first, 'voce@email.com');
  await tester.enterText(find.byType(TextField).last, 'senha123');
  await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
  await tester.pumpAndSettle();
}

/// Deixa os timers de auto-dismiss terminarem antes do fim do teste.
Future<void> _drainToasts(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 4));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    tokenManager.clearTokens();
    authStorage = InMemoryAuthStorage();
    api.httpClientAdapter = FakeAdapter(defaultHandler);
  });

  tearDown(tokenManager.clearTokens);

  testWidgets('abrir outra tela fecha o aviso da anterior', (tester) async {
    await _signIn(tester);
    expect(find.text('Sessão iniciada'), findsOneWidget);

    await tester.tap(find.text('Depositar'));
    await tester.pumpAndSettle();

    expect(find.text('Sessão iniciada'), findsNothing);
    await _drainToasts(tester);
  });

  testWidgets('o aviso não cobre o botão de voltar', (tester) async {
    await _signIn(tester);
    await tester.tap(find.text('Depositar'));
    await tester.pumpAndSettle();
    expect(find.byType(DepositScreen), findsOneWidget);

    // Um aviso mostrado na própria tela, como o de "Copiado" da exportação.
    AppToast.success('Copiado, é só colar numa planilha');
    await tester.pumpAndSettle();
    expect(find.text('Copiado, é só colar numa planilha'), findsOneWidget);

    // Com o aviso na tela, o primeiro toque no voltar já volta.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(DepositScreen), findsNothing);
    await _drainToasts(tester);
  });
}
