/// Escala de espaçamento do app, na grade de 4px.
///
/// Os meios-passos de 6, 10 e 14 saíram: cada tela usava um deles num lugar
/// diferente, e o ritmo entre blocos parecidos não batia. [xxs] fica para
/// ajustes finos dentro de um controle pequeno.
class AppSpacing {
  const AppSpacing._();

  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
}

/// Escala de raio. O app usava oito valores distintos para uma escala de
/// três, então metade dos `BorderRadius` eram literais — vários repetindo um
/// token que já existia.
class AppRadius {
  const AppRadius._();

  /// Detalhes finos: trilho de progresso, faixa de acento.
  static const double xs = 4;

  /// Pílulas pequenas: tags, chips de status.
  static const double sm = 8;

  /// Padrão: cards de lista, campos, botões, toast.
  static const double md = 18;

  /// Superfícies grandes: diálogos, card primário, seletor segmentado.
  static const double lg = 24;

  /// Cápsula — o valor é só grande o bastante para arredondar por completo.
  static const double pill = 999;
}
