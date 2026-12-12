import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fatura/data/api/api_client.dart';
import 'package:fatura/data/api/auth_storage.dart';
import 'package:fatura/data/api/token_manager.dart';
import 'package:fatura/features/purchase_form/edit_purchase_screen.dart';
import 'package:fatura/main.dart';

import 'support/fake_api.dart';

/// Editar compra abre em tela cheia, a partir da lista da Home, com os
/// campos preenchidos; salvar manda PUT e a lixeira da barra manda DELETE
/// depois de confirmar.
Future<void> _openEdit(WidgetTester tester) async {
  await tester.pumpWidget(const FaturaApp());
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).first, 'voce@email.com');
  await tester.enterText(find.byType(TextField).last, 'senha123');
  await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
  await tester.pumpAndSettle();

  final item = find.text('Compra 1');
  await tester.scrollUntilVisible(item, 200, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
  await tester.tap(item);
  await tester.pumpAndSettle();
}

Future<void> _drainToasts(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 4));
  await tester.pumpAndSettle();
}

void main() {
  late FakeAdapter adapter;

  setUp(() {
    tokenManager.clearTokens();
    authStorage = InMemoryAuthStorage();
    adapter = FakeAdapter((options) {
      if (options.path.contains('/purchases/') && options.method != 'GET') {
        return jsonBody({'success': true, 'data': {'id': 'p1'}}, 200);
      }
      return defaultHandler(options);
    });
    api.httpClientAdapter = adapter;
  });

  tearDown(tokenManager.clearTokens);

  testWidgets('tocar numa compra abre a edição em tela, já preenchida', (tester) async {
    await _openEdit(tester);

    expect(find.byType(EditPurchaseScreen), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    expect(find.text('Editar compra'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Compra 1'), findsOneWidget);
    expect(find.byTooltip('Excluir compra'), findsOneWidget);
    await _drainToasts(tester);
  });

  testWidgets('salvar manda PUT e volta para a lista', (tester) async {
    await _openEdit(tester);

    await tester.enterText(find.widgetWithText(TextField, 'Compra 1'), 'Compra renomeada');
    await tester.pumpAndSettle();
    final save = find.widgetWithText(FilledButton, 'Salvar alterações');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    final put = adapter.calls.singleWhere((c) => c.method == 'PUT' && c.path.contains('/purchases/'));
    expect(put.data, containsPair('name', 'Compra renomeada'));
    expect(find.byType(EditPurchaseScreen), findsNothing);
    await _drainToasts(tester);
  });

  testWidgets('a lixeira pede confirmação antes de excluir', (tester) async {
    await _openEdit(tester);

    await tester.tap(find.byTooltip('Excluir compra'));
    await tester.pumpAndSettle();
    expect(find.text('Excluir compra?'), findsOneWidget);

    // Cancelar não apaga nada.
    await tester.tap(find.widgetWithText(OutlinedButton, 'Cancelar'));
    await tester.pumpAndSettle();
    expect(adapter.calls.where((c) => c.method == 'DELETE'), isEmpty);
    expect(find.byType(EditPurchaseScreen), findsOneWidget);

    await tester.tap(find.byTooltip('Excluir compra'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Excluir'));
    await tester.pumpAndSettle();

    expect(adapter.calls.where((c) => c.method == 'DELETE' && c.path.contains('/purchases/p1')), hasLength(1));
    expect(find.byType(EditPurchaseScreen), findsNothing);
    await _drainToasts(tester);
  });
}
