import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/formatters.dart';
import '../../../widgets/grouped_list_card.dart';
import '../../../widgets/avatar_circle.dart';
import '../../../widgets/confirm_delete_dialog.dart';

/// One row on the Cards screen: a credit-card avatar, the card's name and
/// this month's total, and edit/delete buttons. Deleting asks for
/// confirmation via [showConfirmDeleteDialog]. Vive dentro de um
/// [GroupedListCard].
class CardRow extends StatelessWidget {
  const CardRow({
    super.key,
    required this.name,
    required this.hue,
    required this.monthTotal,
    required this.onEdit,
    required this.onDelete,
  });

  final String name;

  /// Cor do cartão já resolvida — escolhida pelo usuário ou derivada do nome.
  final int hue;

  /// Quanto cai neste cartão no mês corrente.
  final double monthTotal;

  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: GroupedListCard.rowPadding.copyWith(right: AppSpacing.xs),
      child: Row(
        children: [
          AvatarCircle(
            label: name,
            hue: hue,
            size: 40,
            child: const Icon(Icons.credit_card, color: AppColors.avatarForeground, size: 18),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: context.text.title, overflow: TextOverflow.ellipsis),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  monthTotal > 0 ? '${formatMoney(monthTotal)} este mês' : 'Nada este mês',
                  style: context.text.caption,
                ),
              ],
            ),
          ),
          // Ícone pequeno para não pesar mais que o nome do cartão, mas alvo
          // de 44px: editar e excluir ficam lado a lado, e errar um pelo
          // outro abre a confirmação de exclusão (Fitts).
          _RowAction(
            icon: Icons.edit_outlined,
            tooltip: 'Editar cartão',
            color: scheme.onSurfaceVariant,
            onPressed: onEdit,
          ),
          _RowAction(
            icon: Icons.delete_outline,
            tooltip: 'Excluir cartão',
            color: scheme.error,
            onPressed: () async {
              final confirmed = await showConfirmDeleteDialog(
                context,
                title: 'Excluir cartão?',
                message: 'Isso vai remover "$name" permanentemente.',
              );
              if (confirmed) onDelete();
            },
          ),
        ],
      ),
    );
  }
}

/// Ação de apoio numa linha de lista: ícone só, sem fundo.
///
/// 44x44 — o mínimo de alvo de toque; o visual continua o de um ícone
/// de 18px sem fundo.
class _RowAction extends StatelessWidget {
  const _RowAction({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      color: color,
      tooltip: tooltip,
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      padding: EdgeInsets.zero,
    );
  }
}
