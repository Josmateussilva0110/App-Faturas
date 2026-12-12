import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/toast/app_toast.dart';
import '../../models/purchase.dart';
import '../../state/app_state.dart';
import '../../widgets/confirm_delete_dialog.dart';
import 'purchase_form_fields.dart';

/// Abre a edição de [purchase] em tela cheia.
///
/// Era um diálogo, e as margens dele tiravam uns 60dp do formulário: em
/// 360dp os rótulos cortavam ("Minha co…", "Dezembr…") e o Salvar ficava
/// três rolagens abaixo. Em tela, editar fica igual a criar.
Future<void> openEditPurchase(BuildContext context, Purchase purchase) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => EditPurchaseScreen(purchase: purchase)),
  );
}

/// "Editar compra": os mesmos campos da [AddPurchaseScreen], já preenchidos,
/// e a exclusão na barra superior.
class EditPurchaseScreen extends StatelessWidget {
  const EditPurchaseScreen({super.key, required this.purchase});

  final Purchase purchase;

  Future<void> _delete(BuildContext context) async {
    final confirmed = await showConfirmDeleteDialog(
      context,
      title: 'Excluir compra?',
      message: 'Isso vai remover "${purchase.name}" permanentemente.',
    );
    if (!confirmed || !context.mounted) return;
    try {
      await context.read<AppState>().deletePurchase(purchase.id);
      if (context.mounted) Navigator.of(context).pop();
      AppToast.success('Compra excluída');
    } catch (_) {
      AppToast.error('Não foi possível excluir a compra');
    }
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surfaceContainerLow,
      appBar: AppBar(
        title: const Text('Editar compra'),
        backgroundColor: scheme.surfaceContainerLow,
        actions: [
          // No canto, longe do "Salvar alterações": excluir é raro e não tem
          // volta, então não fica ao alcance de um toque errado no fim do
          // formulário. A confirmação continua antes de apagar.
          IconButton(
            onPressed: () => _delete(context),
            icon: const Icon(Icons.delete_outline),
            color: scheme.error,
            tooltip: 'Excluir compra',
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: PurchaseFormFields(
            cards: appState.cards,
            submitLabel: 'Salvar alterações',
            initialIsOther: purchase.isOther,
            initialPerson: purchase.person,
            initialName: purchase.name,
            initialAmount: _stripTrailingZero(purchase.amount),
            initialInstallments: purchase.installments.toString(),
            initialStartOffset: purchase.startAbs - appState.currentAbs,
            initialCardId: purchase.cardId,
            onSubmit: (values) async {
              try {
                await context.read<AppState>().updatePurchase(
                      purchase.copyWith(
                        name: values.name,
                        amount: values.amount,
                        installments: values.installments,
                        isOther: values.isOther,
                        person: values.person,
                        cardId: values.cardId,
                        startAbs: appState.currentAbs + values.startOffset,
                      ),
                    );
                if (context.mounted) Navigator.of(context).pop();
                AppToast.success('Compra atualizada');
              } catch (_) {
                AppToast.error('Não foi possível salvar as alterações');
              }
            },
          ),
        ),
      ),
    );
  }

  String _stripTrailingZero(double amount) {
    final text = amount.toStringAsFixed(2);
    // Vírgula, como o resto do app mostra dinheiro.
    return (text.endsWith('.00') ? text.substring(0, text.length - 3) : text).replaceAll('.', ',');
  }
}
