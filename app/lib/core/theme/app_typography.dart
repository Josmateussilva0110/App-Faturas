import 'package:flutter/material.dart';

/// A escala tipográfica do app, por papel.
///
/// Papel, não slot do Material: `titleMedium` não diz se serve para um valor
/// em dinheiro ou para o nome de uma compra, e essa ambiguidade foi o que
/// produziu 68 `TextStyle` inline com 14 tamanhos diferentes — e o mesmo
/// papel saindo com pesos diferentes em telas vizinhas.
///
/// Use por `context.text`.
@immutable
class AppTypography extends ThemeExtension<AppTypography> {
  const AppTypography({
    required this.hero,
    required this.money,
    required this.title,
    required this.body,
    required this.label,
    required this.field,
    required this.caption,
  });

  factory AppTypography.of(ColorScheme scheme) {
    return AppTypography(
      // Hierarquia pelo tamanho e pela cor, não pelo peso: o app já foi
      // 700/800 em quase tudo, e com tudo pesado nada se destacava. 600 fica
      // só para números e títulos de linha; o resto é 500 ou 400.
      //
      // Sem letterSpacing negativo: abaixo de ~40px ele aperta os dígitos e
      // atrapalha a leitura dos valores.
      hero: const TextStyle(fontFamily: fontFamily, fontSize: 34, fontWeight: FontWeight.w600, fontFeatures: _tabular),
      money: const TextStyle(fontFamily: fontFamily, fontSize: 16, fontWeight: FontWeight.w600, fontFeatures: _tabular),
      title: const TextStyle(fontFamily: fontFamily, fontSize: 15, fontWeight: FontWeight.w500),
      body: const TextStyle(fontFamily: fontFamily, fontSize: 14, fontWeight: FontWeight.w500, fontFeatures: _tabular),
      label: const TextStyle(fontFamily: fontFamily, fontSize: 14, fontWeight: FontWeight.w500),
      field: TextStyle(fontFamily: fontFamily, fontSize: 12, color: scheme.onSurfaceVariant, fontFeatures: _tabular),
      // 12 é o piso: 11px some em telas de densidade média.
      caption: TextStyle(fontFamily: fontFamily, fontSize: 12, color: scheme.onSurfaceVariant, fontFeatures: _tabular),
    );
  }

  /// Fonte do app inteiro, registrada no pubspec. O tema a aplica no
  /// `ThemeData`; quem monta um `TextStyle` que não herda do texto em volta
  /// (estilo de botão, de AppBar) precisa repeti-la.
  static const fontFamily = 'Manrope';

  /// Dígitos de largura fixa: os valores de uma lista se alinham em coluna,
  /// como num extrato, e um total que muda não faz o texto vizinho dançar.
  static const _tabular = [FontFeature.tabularFigures()];

  /// O número herói de uma tela — o total do mês no card primário.
  final TextStyle hero;

  /// Valor em dinheiro dentro de uma linha ou de um rodapé de total.
  final TextStyle money;

  /// Título de uma linha de lista: nome da compra, do cartão, da pessoa.
  final TextStyle title;

  /// Texto corrente com algum peso: rótulo do seletor de mês, item de lista
  /// de dinheiro.
  final TextStyle body;

  /// Cabeçalho de seção e mensagens de estado.
  final TextStyle label;

  /// Rótulo de campo de formulário e legendas. Já vem apagado.
  final TextStyle field;

  /// O menor nível: tags, metadados sob uma linha. Já vem apagado.
  final TextStyle caption;

  @override
  AppTypography copyWith({
    TextStyle? hero,
    TextStyle? money,
    TextStyle? title,
    TextStyle? body,
    TextStyle? label,
    TextStyle? field,
    TextStyle? caption,
  }) {
    return AppTypography(
      hero: hero ?? this.hero,
      money: money ?? this.money,
      title: title ?? this.title,
      body: body ?? this.body,
      label: label ?? this.label,
      field: field ?? this.field,
      caption: caption ?? this.caption,
    );
  }

  @override
  AppTypography lerp(AppTypography? other, double t) {
    if (other == null) return this;
    return AppTypography(
      hero: TextStyle.lerp(hero, other.hero, t)!,
      money: TextStyle.lerp(money, other.money, t)!,
      title: TextStyle.lerp(title, other.title, t)!,
      body: TextStyle.lerp(body, other.body, t)!,
      label: TextStyle.lerp(label, other.label, t)!,
      field: TextStyle.lerp(field, other.field, t)!,
      caption: TextStyle.lerp(caption, other.caption, t)!,
    );
  }
}

extension AppTypographyContext on BuildContext {
  AppTypography get text => Theme.of(this).extension<AppTypography>()!;
}
