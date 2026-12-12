import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fatura/core/utils/formatters.dart';
import 'package:fatura/data/api/api_client.dart';
import 'package:fatura/data/api/auth_storage.dart';
import 'package:fatura/data/api/token_manager.dart';
import 'package:fatura/features/monthly/monthly_screen.dart';
import 'package:fatura/main.dart';
import 'package:fatura/models/auth_data.dart';

import 'support/fake_api.dart';

/// Boots the app and lets `AppState.load` finish. The welcome screen is
/// static, so `pumpAndSettle` alone would return before the repository's
/// simulated latency has elapsed and leave its timers pending.
Future<void> _pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(const FaturaApp());
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
}

/// Completes the login form with the credentials [defaultHandler] accepts.
Future<void> _signIn(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).first, 'voce@email.com');
  await tester.enterText(find.byType(TextField).last, 'senha123');
  await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
  await tester.pumpAndSettle();
}

/// Meses abre com a visão geral e o gráfico; a conferência fica abaixo da
/// primeira dobra, e a lista preguiçosa só a monta depois de rolar.
Future<void> _scrollMonthlyTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    200,
    scrollable: find.descendant(of: find.byType(MonthlyScreen), matching: find.byType(Scrollable)).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    tokenManager.clearTokens();
    authStorage = InMemoryAuthStorage();
    // Default: the backend accepts the login and serves the profile.
    // Individual tests override it.
    api.httpClientAdapter = FakeAdapter(defaultHandler);
  });

  tearDown(tokenManager.clearTokens);

  testWidgets('App opens on the welcome screen', (tester) async {
    await _pumpApp(tester);

    expect(find.text('Faturas'), findsOneWidget);
    expect(find.text('Suas contas do mês,\nsob controle.'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Entrar'), findsOneWidget);
  });

  testWidgets('Login requires an email and a password', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Bem-vindo de volta'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('Informe seu email.'), findsOneWidget);
    expect(find.text('Informe sua senha.'), findsOneWidget);
    // Still on the login screen — nothing was submitted.
    expect(find.text('Bem-vindo de volta'), findsOneWidget);
  });

  testWidgets('Signing in shows the Home tab with bottom navigation', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'voce@email.com');
    await tester.enterText(find.byType(TextField).last, 'senha123');
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();

    // The session returned by the backend is now the active one.
    expect(tokenManager.accessToken, 'access-1');
    // A Home não tem AppBar: abre na saudação e no card do mês.
    expect(find.text('Total do mês'), findsOneWidget);
    expect(find.byTooltip('Início'), findsOneWidget);

    await tester.tap(find.byTooltip('Cartões'));
    await tester.pumpAndSettle();
    expect(find.text('Nubank'), findsOneWidget);

    // Let the success toast time out so its timer doesn't outlive the test.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('A aba Meses confere a fatura informada contra o registrado', (tester) async {
    await _pumpApp(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'voce@email.com');
    await tester.enterText(find.byType(TextField).last, 'senha123');
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Meses'));
    await tester.pumpAndSettle();

    await _scrollMonthlyTo(tester, find.text('Conferência da fatura'));
    expect(find.text('Conferência da fatura'), findsOneWidget);
    await _scrollMonthlyTo(tester, find.text('Bateu exatamente com a fatura.'));
    // Fatura (165) e registrado (165) batem: estado "Confere" — no bolso da
    // carteira e no detalhe do cartão aberto.
    expect(find.text('Confere'), findsNWidgets(2));
    expect(find.text('Bateu exatamente com a fatura.'), findsOneWidget);

    // O diálogo abre com o valor atual e mostra o total registrado.
    await tester.tap(find.text('Bateu exatamente com a fatura.'));
    await tester.pumpAndSettle();
    expect(find.text('Fatura · Nubank'), findsOneWidget);
    expect(find.text('Registrado no app: R\$ 165,00'), findsOneWidget);

    await tester.tap(find.widgetWithText(OutlinedButton, 'Cancelar'));
    await tester.pumpAndSettle();

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('O seletor de mês da aba Meses navega e volta para hoje', (tester) async {
    await _pumpApp(tester);
    await _signIn(tester);

    await tester.tap(find.byTooltip('Meses'));
    await tester.pumpAndSettle();

    final current = formatMonthLabel(currentAbsoluteMonth());
    final next = formatMonthLabel(currentAbsoluteMonth() + 1);

    // O seletor mora no corpo, não mais na AppBar: a AppBar tem o título fixo.
    expect(find.widgetWithText(AppBar, 'Meses'), findsOneWidget);
    expect(find.text(current), findsOneWidget);
    // Sem sair do mês atual, "Hoje" não tem o que fazer e não aparece.
    expect(find.text('Hoje'), findsNothing);

    await tester.tap(find.byTooltip('Próximo mês'));
    await tester.pumpAndSettle();
    expect(find.text(next), findsOneWidget);
    expect(find.text('Hoje'), findsOneWidget);

    await tester.tap(find.text('Hoje'));
    await tester.pumpAndSettle();
    expect(find.text(current), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('Puxar para baixo recarrega os dados do servidor', (tester) async {
    final adapter = FakeAdapter(defaultHandler);
    api.httpClientAdapter = adapter;

    await _pumpApp(tester);
    await _signIn(tester);

    int cardRequests() =>
        adapter.calls.where((c) => c.path.contains('/cards')).length;
    final before = cardRequests();
    expect(before, greaterThan(0));

    await tester.fling(find.byType(ListView), const Offset(0, 320), 1200);
    await tester.pumpAndSettle();

    // A carga inteira roda de novo, não só a lista visível.
    expect(cardRequests(), greaterThan(before));

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('Wrong credentials keep the user on the login screen', (tester) async {
    api.httpClientAdapter = FakeAdapter(
      (_) => jsonBody({'success': false, 'message': 'Email ou senha incorreto'}, 401),
    );

    await _pumpApp(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'voce@email.com');
    await tester.enterText(find.byType(TextField).last, 'errada');
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('Bem-vindo de volta'), findsOneWidget);
    expect(find.text('Email ou senha incorreto'), findsOneWidget);
    expect(tokenManager.accessToken, isNull);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('A 422 puts the backend message under the field', (tester) async {
    api.httpClientAdapter = FakeAdapter(
      (_) => jsonBody({
        'success': false,
        'message': 'Erro de validação',
        'errors': [
          {'field': 'password', 'message': 'Senha é obrigatória.'},
        ],
      }, 422),
    );

    await _pumpApp(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'voce@email.com');
    await tester.enterText(find.byType(TextField).last, 'x');
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();

    expect(find.text('Senha é obrigatória.'), findsWidgets);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });

  testWidgets('A stored session opens straight into the app', (tester) async {
    await authStorage.save(AuthData.fromJson(fakeSession()));

    await _pumpApp(tester);

    // No welcome screen, no login: the session was restored at boot.
    expect(find.widgetWithText(FilledButton, 'Entrar'), findsNothing);
    expect(find.text('Total do mês'), findsOneWidget);
    expect(find.byTooltip('Início'), findsOneWidget);
    expect(tokenManager.accessToken, 'access-1');
  });

  testWidgets('The profile shows the account from the backend', (tester) async {
    await authStorage.save(AuthData.fromJson(fakeSession()));
    await _pumpApp(tester);

    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();

    expect(find.text('Mateus'), findsOneWidget);
    expect(find.text('mateus@email.com'), findsOneWidget);
  });

  testWidgets('Signing out clears the session and returns to the welcome screen',
      (tester) async {
    await authStorage.save(AuthData.fromJson(fakeSession()));
    await _pumpApp(tester);

    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sair da conta'));
    await tester.pumpAndSettle();

    // Cancelar mantém a sessão: a confirmação existe para o toque perdido.
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(tokenManager.accessToken, isNotNull);

    await tester.tap(find.text('Sair da conta'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sair'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilledButton, 'Entrar'), findsOneWidget);
    expect(tokenManager.accessToken, isNull);
    expect(tokenManager.refreshToken, isNull);
    // Nothing left on disk — the next launch lands on the welcome screen.
    expect(await authStorage.read(), isNull);
  });

  testWidgets('An account without a username falls back to the email', (tester) async {
    api.httpClientAdapter = FakeAdapter((options) {
      if (options.path.contains('/profile')) {
        return jsonBody({
          'success': true,
          'data': fakeProfile(username: '', email: 'semnome@email.com'),
        }, 200);
      }
      // O resto (cartões, compras) segue o handler padrão.
      return defaultHandler(options);
    });
    await authStorage.save(AuthData.fromJson(fakeSession()));
    await _pumpApp(tester);

    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();

    // Shown once as the name, not duplicated on the line below it.
    expect(find.text('semnome@email.com'), findsOneWidget);
  });

  testWidgets('Depositar cria salário pelo diálogo do "+"', (tester) async {
    final adapter = FakeAdapter((options) {
      if (options.method == 'POST' && options.path.contains('/salaries')) {
        return jsonBody({'success': true, 'data': {'id': 's2'}}, 201);
      }
      return defaultHandler(options);
    });
    api.httpClientAdapter = adapter;

    await _pumpApp(tester);
    await _signIn(tester);

    await tester.tap(find.text('Depositar'));
    await tester.pumpAndSettle();

    final add = find.byTooltip('Adicionar salário');
    await tester.dragUntilVisible(add, find.byType(ListView), const Offset(0, -200));
    await tester.pumpAndSettle();
    await tester.tap(add);
    await tester.pumpAndSettle();

    // Abre vazio, com o título de criação — não o de edição.
    expect(find.text('Novo salário'), findsOneWidget);
    final fields = find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField));
    await tester.enterText(fields.at(0), 'Freela');
    await tester.enterText(fields.at(1), '800');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Salvar'));
    await tester.pumpAndSettle();

    final post = adapter.calls.singleWhere((c) => c.method == 'POST' && c.path.contains('/salaries'));
    expect(post.data, containsPair('name', 'Freela'));
    expect(find.text('Freela'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });
}
