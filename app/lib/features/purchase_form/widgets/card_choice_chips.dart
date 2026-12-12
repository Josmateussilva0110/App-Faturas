import '../../../widgets/empty_state.dart';
import '../../cards/cards_screen.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_palette.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../models/card_model.dart';

/// Grade de cartões para escolher em qual a compra foi feita.
/// Shared by the add and edit purchase forms.
class CardChoiceChips extends StatelessWidget {
  const CardChoiceChips({
    super.key,
    required this.cards,
    required this.selectedId,
    required this.onSelect,
  });

  final List<CardModel> cards;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    // Sem cartão nenhum o Wrap ficava vazio e o botão de salvar nunca
    // habilitava, porque a validação exige um cartão — sem nada na tela
    // dizendo o que faltava. É o caminho de todo usuário novo.
    if (cards.isEmpty) {
      return EmptyState(
        message: 'Cadastre um cartão para lançar a compra nele',
        icon: Icons.credit_card_off_outlined,
        action: FilledButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const CardsScreen()),
          ),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Cadastrar cartão'),
        ),
      );
    }

    // Grade de duas colunas com blocos da mesma largura: no Wrap cada chip
    // tinha o tamanho do nome, e as linhas saíam tortas (dois em cima, um
    // embaixo, sem alinhar com nada).
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppSpacing.sm;
        final columns = constraints.maxWidth >= 520 ? 3 : 2;
        final tileWidth = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final card in cards)
              SizedBox(
                width: tileWidth,
                child: _CardTile(
                  card: card,
                  selected: card.id == selectedId,
                  onTap: () => onSelect(card.id),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Um cartão da grade: a miniatura na cor dele, o nome e, se escolhido, a
/// borda e o check no teal do app.
class _CardTile extends StatelessWidget {
  const _CardTile({required this.card, required this.selected, required this.onTap});

  final CardModel card;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = context.palette;
    final radius = BorderRadius.circular(AppRadius.md);

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: 'Cartão ${card.name}',
      excludeSemantics: true,
      child: Material(
        color: selected ? scheme.primary.withValues(alpha: palette.dark ? 0.16 : 0.08) : palette.trackSurface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? scheme.primary : Colors.transparent,
            width: 1.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            // 52px: acima dos 48 de alvo de toque (Fitts), com folga para o
            // nome quebrar em duas linhas sem o bloco crescer aos saltos.
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
              child: Row(
                children: [
                  // Miniatura de cartão em vez de bolinha: lê como "cartão"
                  // e mostra a mesma cor da carteira e da Home.
                  Container(
                    width: 22,
                    height: 15,
                    decoration: BoxDecoration(
                      color: palette.avatarBackground(card.resolvedHue),
                      borderRadius: BorderRadius.circular(AppRadius.xs),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      card.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.label.copyWith(
                        color: scheme.onSurface,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  ),
                  if (selected) ...[
                    const SizedBox(width: AppSpacing.xs),
                    Icon(Icons.check_circle, size: 18, color: scheme.primary),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
