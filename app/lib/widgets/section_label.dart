import 'package:flutter/material.dart';

import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';

/// Small section heading, em capitalização normal ("Conferência da fatura").
///
/// Já foi caixa alta por padrão. O redesign tirou: com sete telas empilhando
/// títulos gritados, a caixa alta deixava de destacar e virava ruído — e ela
/// lê mais devagar que a frase normal. Texto e ícone ficam no mesmo cinza
/// apagado: um ícone colorido por seção competia com as cores que carregam
/// significado (cartões, status da fatura, entrada e saída).
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).colorScheme.onSurfaceVariant;
    final style = context.text.label.copyWith(color: textColor);
    if (icon == null) return Text(text, style: style);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: textColor),
        const SizedBox(width: AppSpacing.sm),
        Text(text, style: style),
      ],
    );
  }
}
