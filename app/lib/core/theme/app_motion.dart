import 'package:flutter/animation.dart';

/// Curva e durações das animações do app.
///
/// Uma curva só para tudo: cada tela tinha a sua (easeOut, easeOutCubic), e
/// a carteira da conferência animava cartão e detalhe com curvas diferentes
/// lado a lado. Esta desacelera forte no fim, então o movimento chega
/// depressa e assenta sem quicar.
class AppMotion {
  const AppMotion._();

  static const Curve curve = Cubic(0.22, 1, 0.36, 1);

  /// Retorno de toque: alternar aba, seleção.
  static const Duration fast = Duration(milliseconds: 180);

  /// Coisas que aparecem ou trocam: toast, detalhe que muda.
  static const Duration medium = Duration(milliseconds: 220);

  /// Mudanças de layout: cartões da carteira trocando de lugar.
  static const Duration slow = Duration(milliseconds: 360);
}
