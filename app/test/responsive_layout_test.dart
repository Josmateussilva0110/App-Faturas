import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fatura/data/api/api_client.dart';
import 'package:fatura/data/api/auth_storage.dart';
import 'package:fatura/data/api/token_manager.dart';
import 'package:fatura/main.dart';

import 'support/fake_api.dart';

/// Percorre o app em vários tamanhos de tela procurando layout quebrado
/// (RenderFlex estourado, texto saindo da caixa).
///
/// Os outros testes rodam com a fonte de teste (Ahem) e dados pequenos, e aí
/// estouro não aparece. Aqui a Manrope de verdade é carregada e os dados são
/// "pesados" de propósito: nomes longos e valores na casa dos milhares, que
/// é onde uma linha apertada costuma quebrar.

class _Screen {
  const _Screen(this.name, this.width, this.height, {this.textScale = 1.0});
  final String name;
  final double width;
  final double height;
  final double textScale;
}

const _screens = [
  _Screen('pequeno 320x568', 320, 568),
  _Screen('compacto 360x640', 360, 640),
  _Screen('comum 360x800', 360, 800),
  _Screen('médio 393x852', 393, 852),
  _Screen('grande 412x915', 412, 915),
  _Screen('tablet 800x1280', 800, 1280),
  // Fonte do sistema aumentada (acessibilidade), num celular comum.
  _Screen('fonte 130% 360x800', 360, 800, textScale: 1.3),
  _Screen('fonte 130% 320x568', 320, 568, textScale: 1.3),
];

int get _thisMonth => DateTime.now().year * 12 + DateTime.now().month - 1;

ResponseBody _heavyHandler(RequestOptions options) {
  Map<String, dynamic> ok(Object data) => {'success': true, 'data': data};
  final path = options.path;
  if (options.method != 'GET') return defaultHandler(options);
  if (path.contains('/profile')) {
    return jsonBody(ok(fakeProfile(username: 'Maria Eduarda Albuquerque', spendingLimit: 15000)), 200);
  }
  if (path.contains('/cards')) {
    return jsonBody(
      ok([
        {'id': 'c1', 'name': 'Nubank Ultravioleta Black', 'color_hue': 292},
        {'id': 'c2', 'name': 'Itaú Personnalité Visa Infinite', 'color_hue': 48},
        {'id': 'c3', 'name': 'Inter', 'color_hue': 26},
        {'id': 'c4', 'name': 'Banco do Brasil Ourocard', 'color_hue': 214},
      ]),
      200,
    );
  }
  if (path.contains('/purchases')) {
    return jsonBody(
      ok([
        for (var i = 0; i < 12; i++)
          {
            'id': 'p$i',
            'card_id': 'c${i % 4 + 1}',
            'name': i.isEven ? 'Geladeira Frost Free Inverse 480 litros $i' : 'Mercado $i',
            'amount': i.isEven ? 12345.67 : 89.9,
            'installments': i.isEven ? 12 : 1,
            'is_other': i % 3 == 0,
            'person': i % 3 == 0 ? 'Joaquim Pedro de Alcântara' : '',
            'start_abs': _thisMonth - (i % 3),
          },
      ]),
      200,
    );
  }
  if (path.contains('/salaries')) {
    return jsonBody(
      ok([
        {'id': 's1', 'name': 'Salário empresa principal com nome longo', 'amount': 18750.0},
        {'id': 's2', 'name': 'Freela', 'amount': 2300.5},
      ]),
      200,
    );
  }
  if (path.contains('/expenses')) {
    return jsonBody(
      ok([
        for (var i = 0; i < 6; i++)
          {'id': 'e$i', 'name': i.isEven ? 'Aluguel do apartamento e condomínio $i' : 'Água', 'amount': 3279.45},
      ]),
      200,
    );
  }
  if (path.contains('/statements')) {
    return jsonBody(
      ok([
        {'id': 'st1', 'card_id': 'c1', 'month_abs': _thisMonth, 'amount': 23456.78},
        {'id': 'st2', 'card_id': 'c2', 'month_abs': _thisMonth, 'amount': 10.0},
      ]),
      200,
    );
  }
  return defaultHandler(options);
}

/// Rola a lista principal da tela até o fim, montando os itens preguiçosos
/// pelo caminho — estouro só é detectado no que chegou a ser construído.
Future<void> _scrollThrough(WidgetTester tester) async {
  final scrollables = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down);
  if (scrollables.evaluate().isEmpty) return;
  for (var i = 0; i < 15; i++) {
    final state = tester.state<ScrollableState>(scrollables.first);
    final position = state.position;
    if (position.pixels >= position.maxScrollExtent) break;
    position.jumpTo((position.pixels + 400).clamp(0, position.maxScrollExtent));
    await tester.pumpAndSettle();
  }
}

/// Volta a lista da tela ao topo (o [_scrollThrough] deixa no fim).
Future<void> _scrollToTop(WidgetTester tester) async {
  final scrollables = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down);
  if (scrollables.evaluate().isEmpty) return;
  tester.state<ScrollableState>(scrollables.first).position.jumpTo(0);
  await tester.pumpAndSettle();
}

Future<void> _visit(WidgetTester tester, List<String> log, String where, Future<void> Function() action) async {
  final before = log.length;
  await action();
  await tester.pumpAndSettle();
  await _scrollThrough(tester);
  for (var i = before; i < log.length; i++) {
    log[i] = '[$where] ${log[i]}';
  }
}

Future<void> _closeDialog(WidgetTester tester) async {
  final close = find.byTooltip('Fechar');
  if (close.evaluate().isNotEmpty) {
    await tester.tap(close.first);
  } else {
    await tester.tapAt(const Offset(5, 5));
  }
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    final bytes = File('assets/fonts/Manrope-Variable.ttf').readAsBytesSync();
    await (FontLoader('Manrope')..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
  });

  setUp(() {
    tokenManager.clearTokens();
    authStorage = InMemoryAuthStorage();
    api.httpClientAdapter = FakeAdapter(_heavyHandler);
  });

  tearDown(tokenManager.clearTokens);

  for (final screen in _screens) {
    testWidgets('nada estoura em ${screen.name}', (tester) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = Size(screen.width * 3, screen.height * 3);
      tester.platformDispatcher.textScaleFactorTestValue = screen.textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      // Junta todos os erros de layout em vez de parar no primeiro, para o
      // relatório dizer de uma vez tudo que quebra nesse tamanho.
      final errors = <String>[];
      final previous = FlutterError.onError;
      FlutterError.onError = (details) {
        final first = details.exceptionAsString().split('\n').first;
        // O "widget que causou o erro" aponta o arquivo e a linha do Row.
        final where = RegExp(r'lib/[\w/]+\.dart:\d+').firstMatch(details.toString())?.group(0);
        errors.add(where == null ? first : '$first ($where)');
      };

      try {
        await _visit(tester, errors, 'Boas-vindas', () async {
          await tester.pumpWidget(const FaturaApp());
          await tester.pump(const Duration(milliseconds: 300));
        });
        await _visit(tester, errors, 'Login', () => tester.tap(find.widgetWithText(FilledButton, 'Entrar')));
        await _visit(tester, errors, 'Início', () async {
          await tester.enterText(find.byType(TextField).first, 'voce@email.com');
          await tester.enterText(find.byType(TextField).last, 'senha123');
          await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
        });

        // Ações do card de destaque ficam no topo da Home.
        await _scrollToTop(tester);
        await _visit(tester, errors, 'Nova compra', () => tester.tap(find.text('Nova compra')));
        await tester.pageBack();
        await tester.pumpAndSettle();
        await _scrollToTop(tester);
        await _visit(tester, errors, 'Depositar', () => tester.tap(find.text('Depositar')));
        await _visit(tester, errors, 'Depositar › nova despesa', () async {
          final add = find.byTooltip('Adicionar despesa');
          await tester.ensureVisible(add);
          await tester.pumpAndSettle();
          await tester.tap(add);
        });
        await _closeDialog(tester);
        await tester.pageBack();
        await tester.pumpAndSettle();

        // Editar compra: a de nome longo, que é a que aperta os campos.
        await _scrollToTop(tester);
        // Sem `.first` na busca: numa lista preguiçosa o item ainda não existe
        // antes de rolar, e o `.first` lançaria em vez de continuar rolando.
        final purchase = find.text('Geladeira Frost Free Inverse 480 litros 0');
        await tester.scrollUntilVisible(purchase, 200, scrollable: find.byType(Scrollable).first);
        await tester.pumpAndSettle();
        await _visit(tester, errors, 'Editar compra', () => tester.tap(purchase.first));
        await tester.pageBack();
        await tester.pumpAndSettle();

        await _visit(tester, errors, 'Meses', () => tester.tap(find.byTooltip('Meses')));
        await _visit(tester, errors, 'Pessoas', () => tester.tap(find.byTooltip('Pessoas')));
        await _visit(tester, errors, 'Cartões', () => tester.tap(find.byTooltip('Cartões')));
        await _visit(tester, errors, 'Cartões › novo', () async {
          await tester.ensureVisible(find.byTooltip('Novo cartão'));
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Novo cartão'));
        });
        await _closeDialog(tester);
        await _visit(tester, errors, 'Perfil', () => tester.tap(find.byTooltip('Perfil')));
        await _visit(tester, errors, 'Alterar senha', () async {
          final link = find.text('Alterar senha');
          await tester.ensureVisible(link.first);
          await tester.pumpAndSettle();
          await tester.tap(link.first);
        });

        // Toasts com auto-dismiss não podem ficar pendurados no fim do teste.
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      } finally {
        FlutterError.onError = previous;
      }

      expect(errors.toSet().toList(), isEmpty, reason: 'Layout quebrou em ${screen.name}');
    });
  }
}
