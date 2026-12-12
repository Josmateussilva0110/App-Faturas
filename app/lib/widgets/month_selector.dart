import 'package:flutter/material.dart';

import '../core/theme/app_palette.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_typography.dart';
import '../core/utils/formatters.dart';

/// The month browser used by every screen that looks at one month at a time
/// (Meses, Pessoas, Depositar).
///
/// [offset] is counted from the current month, and [onChanged] receives the
/// new one — a single callback instead of three, so the screen keeps one
/// source of truth for which month it is showing. The "Hoje" shortcut only
/// appears away from the current month, where it has something to do.
class MonthSelector extends StatelessWidget {
  const MonthSelector({
    super.key,
    required this.offset,
    required this.currentAbs,
    required this.onChanged,
    this.color,
  });

  /// Fundo da pílula. O padrão é branco sobre a página; dentro de um card
  /// branco passe um tom de trilho, senão o seletor some.
  final Color? color;

  final int offset;
  final int currentAbs;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = context.palette;

    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(
        color: color ?? palette.softSurface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: palette.dark ? Border.all(color: palette.softBorder) : null,
      ),
      child: Row(
        children: [
          _Arrow(
            icon: Icons.chevron_left,
            tooltip: 'Mês anterior',
            onPressed: () => onChanged(offset - 1),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.calendar_today_outlined, size: 16, color: scheme.onSurfaceVariant),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    formatMonthLabel(currentAbs + offset),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: context.text.body,
                  ),
                ),
              ],
            ),
          ),
          _Arrow(
            icon: Icons.chevron_right,
            tooltip: 'Próximo mês',
            onPressed: () => onChanged(offset + 1),
          ),
          if (offset != 0) ...[
            const SizedBox(width: AppSpacing.xs),
            _TodayChip(onPressed: () => onChanged(0)),
          ],
        ],
      ),
    );
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      tooltip: tooltip,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      // 44px de alvo (Fitts): com 32 o toque escorregava para o mês errado
      // no celular. O ícone continua do mesmo tamanho.
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      padding: EdgeInsets.zero,
    );
  }
}

/// O atalho para o mês corrente, como pílula pequena.
///
/// Era um `TextButton` de altura cheia, que pesava tanto quanto as setas
/// sendo um atalho secundário — e só aparece fora do mês corrente, onde tem
/// o que fazer.
class _TodayChip extends StatelessWidget {
  const _TodayChip({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    // A pílula continua pequena, mas o toque vale numa área de 44px de altura
    // em volta dela (Fitts): a pílula sozinha tinha uns 28px.
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onPressed,
        customBorder: const StadiumBorder(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Center(
            widthFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: palette.trackSurface,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xsPlus),
                child: Text(
                  'Hoje',
                  style: context.text.caption.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
