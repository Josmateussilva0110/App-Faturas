import 'package:flutter/material.dart';

/// Fixed color tokens that Material's generated [ColorScheme] doesn't cover:
/// hue-based tags/avatars for people and cards, matching the design
/// prototype's per-label color hashing.
class AppColors {
  const AppColors._();

  /// Semente do esquema. Grafite, não uma cor: o app é neutro de propósito
  /// e a cor fica para o que carrega significado — cartões, pessoas,
  /// categorias e o gráfico.
  static const Color seed = Color(0xFF2B2B2F);

  // ── Destaque (teal) ─────────────────────────────────────────────────
  // A única cor de marca, e vai só no que é ação ou estado ativo (botão
  // principal, aba e opção selecionadas, foco). Teal porque não se confunde
  // com o âmbar de "perto do limite" nem com o vermelho de "passou", e não
  // lê como "saldo positivo" como um verde leria. Contraste: #0F766E sobre
  // branco ≈ 5,4:1; #2DD4BF sobre a página escura ≈ 10:1.
  static const Color accentLight = Color(0xFF0F766E);
  static const Color accentDark = Color(0xFF2DD4BF);
  // No escuro o teal é claro, então o texto em cima dele é escuro.
  static const Color onAccentDark = Color(0xFF042F2E);
  static const Color accentContainerLight = Color(0xFFCCFBF1);
  static const Color onAccentContainerLight = Color(0xFF134E4A);
  static const Color accentContainerDark = Color(0xFF134E4A);
  static const Color onAccentContainerDark = Color(0xFFCCFBF1);

  /// Faixa amarela do círculo de cores. Com a saturação e a luz dos outros
  /// matizes ela vira mostarda, e branco por cima não lê; por isso ganha
  /// tom próprio e texto escuro.
  static bool isYellowHue(int hue) => hue >= 40 && hue <= 70;

  static Color avatarBackground(int hue, {required bool dark}) {
    if (isYellowHue(hue)) {
      return HSLColor.fromAHSL(1, hue.toDouble(), 0.80, dark ? 0.58 : 0.52).toColor();
    }
    return HSLColor.fromAHSL(1, hue.toDouble(), 0.62, dark ? 0.58 : 0.48).toColor();
  }

  static const Color avatarForeground = Colors.white;

  /// Texto e ícones sobre [avatarBackground]: branco, exceto no amarelo.
  static Color avatarForegroundFor(int hue) =>
      isYellowHue(hue) ? const Color(0xFF1C1C1E) : avatarForeground;

  static Color tagBackground(int hue, {required bool dark}) {
    return HSLColor.fromAHSL(1, hue.toDouble(), dark ? 0.38 : 0.80, dark ? 0.24 : 0.93).toColor();
  }

  static Color tagForeground(int hue, {required bool dark}) {
    return HSLColor.fromAHSL(1, hue.toDouble(), 0.55, dark ? 0.86 : 0.30).toColor();
  }

  // ── Section accents ─────────────────────────────────────────────────
  // Fixed hues used to tint section icons across the app (savings, expenses,
  // people, cards...), independent of the per-label hash above. Money-related
  // icons reuse the theme's own `colorScheme.primary` instead of a fixed hue
  // here, so they stay in sync with the seed color.
  static const double hueSavings = 152;
  static const double hueExpense = 22;
  static const double huePeople = 271;
  static const double hueCards = 184;
  static const double hueWarning = 38;

  /// Matizes oferecidos no cadastro do cartão.
  ///
  /// Espaçados o bastante para dois cartões nunca ficarem parecidos. O 48 é
  /// amarelo (entrou no lugar do laranja, 26) e usa texto escuro, ver
  /// [isYellowHue].
  static const List<int> cardHues = [4, 48, 96, 130, 160, 190, 214, 258, 292, 330];

  /// A moderately saturated tint for icons sitting on a plain surface —
  /// rich enough to read as "colorful" without shouting, and light/dark
  /// aware like the tokens above.
  static Color iconTint(double hue, {required bool dark}) {
    return HSLColor.fromAHSL(1, hue, 0.60, dark ? 0.68 : 0.42).toColor();
  }

  // ── Superfícies suaves ──────────────────────────────────────────────
  // No claro o app usa branco puro sobre o cinza da página, o que o
  // ColorScheme gerado não oferece; no escuro os tokens do próprio esquema
  // já resolvem. Ficam aqui para a decisão existir num lugar só.

  /// Fundo de campos de formulário e "pílulas" sobre a página.
  static Color softSurface(ColorScheme scheme, {required bool dark}) {
    return dark ? scheme.surfaceContainerHigh : Colors.white;
  }

  // ── Card de destaque ────────────────────────────────────────────────
  // Escuro nos dois temas: é ele que dá identidade à Home. No tema escuro
  // fica um degrau acima da página, senão some.

  static const Color heroLight = Color(0xFF1E1E21);
  static const Color heroDark = Color(0xFF26262A);
  static const Color onHero = Colors.white;

  /// Borda desses mesmos elementos.
  static Color softBorder(ColorScheme scheme, {required bool dark}) {
    return dark ? scheme.outlineVariant : const Color(0xFFECECEF);
  }

  /// Trilho de fundo do seletor segmentado.
  static Color trackSurface(ColorScheme scheme, {required bool dark}) {
    return dark ? scheme.surfaceContainerHighest : const Color(0xFFEDEDF0);
  }

  /// Destaque do valor quando o gasto passa do limite, sobre o card
  /// primário. Não usa `scheme.error` porque o card já é colorido e a cor de
  /// erro do esquema não contrasta com ele.
  static const Color overLimitOnPrimary = Color(0xFFFFB4AB);
}
