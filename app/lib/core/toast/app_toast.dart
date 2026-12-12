import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_palette.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Global success/error/warning toast, floating at the **top** of the
/// screen — no [BuildContext] required.
///
/// Wire [navigatorKey] into `MaterialApp.navigatorKey` once, then call
/// [AppToast.success]/[error]/[warning] from any screen, dialog, or even an
/// [AppState] method.
class AppToast {
  const AppToast._();

  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static OverlayEntry? _entry;

  /// Ligar em `MaterialApp.navigatorObservers`. Abrir outra tela ou diálogo
  /// fecha o aviso: ele falava da tela anterior, e ficar por cima da nova só
  /// atrapalha o primeiro toque nela.
  static final NavigatorObserver navigatorObserver = _DismissOnPush();

  static void _dismissStale() {
    final stale = _entry;
    if (stale == null) return;
    // Depois do frame: o push ainda está montando a rota. Só remove se for o
    // mesmo aviso, para não apagar um que a tela nova acabou de mostrar.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!identical(_entry, stale)) return;
      stale.remove();
      _entry = null;
    });
  }

  static void success(String message) => _show(message, _ToastKind.success);
  static void warning(String message) => _show(message, _ToastKind.warning);
  static void error(String message) => _show(message, _ToastKind.error);

  static void _show(String message, _ToastKind kind) {
    final overlay = navigatorKey.currentState?.overlay;
    if (overlay == null) return;

    _entry?.remove();
    _entry = null;

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _ToastBanner(
        message: message,
        kind: kind,
        onDismissed: () {
          entry.remove();
          if (identical(_entry, entry)) _entry = null;
        },
      ),
    );
    _entry = entry;
    overlay.insert(entry);
  }
}

enum _ToastKind {
  success(Icons.check_rounded),
  warning(Icons.priority_high_rounded),
  error(Icons.close_rounded);

  const _ToastKind(this.icon);
  final IconData icon;

  /// A cor do tipo vai só no ícone; o fundo é o grafite do card de destaque
  /// nos dois temas. Por isso os tons são os claros, feitos para fundo escuro.
  Color accent(AppPalette palette) => switch (this) {
        _ToastKind.success => AppColors.iconTint(AppColors.hueSavings, dark: true),
        _ToastKind.warning => palette.nearLimitOnHero,
        _ToastKind.error => palette.overLimitOnHero,
      };
}

class _DismissOnPush extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => AppToast._dismissStale();
}

class _ToastBanner extends StatefulWidget {
  const _ToastBanner({
    required this.message,
    required this.kind,
    required this.onDismissed,
  });

  final String message;
  final _ToastKind kind;
  final VoidCallback onDismissed;

  @override
  State<_ToastBanner> createState() => _ToastBannerState();
}

class _ToastBannerState extends State<_ToastBanner> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: AppMotion.medium);
  late final _curved = CurvedAnimation(parent: _controller, curve: AppMotion.curve);
  // Desce só um pouco e cresce de leve: chega sem atravessar a tela.
  late final _offset = Tween<Offset>(begin: const Offset(0, -0.4), end: Offset.zero).animate(_curved);
  late final _scale = Tween<double>(begin: 0.96, end: 1).animate(_curved);

  @override
  void initState() {
    super.initState();
    _controller.forward();
    Future.delayed(const Duration(seconds: 3), _dismiss);
  }

  Future<void> _dismiss() async {
    if (!mounted) return;
    await _controller.reverse();
    // A newer toast may have force-removed this entry (and disposed this
    // state) while the reverse animation was still in flight — don't call
    // onDismissed twice in that case.
    if (!mounted) return;
    widget.onDismissed();
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final accent = widget.kind.accent(palette);

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        child: Padding(
          // Recuo lateral da largura de um botão da AppBar: o aviso fica
          // no meio e deixa livres o "voltar" à esquerda e a ação à
          // direita, que antes ficavam embaixo dele por 3 segundos.
          padding: const EdgeInsets.symmetric(horizontal: kToolbarHeight, vertical: AppSpacing.sm),
          // Largura do conteúdo, centrado: mensagem curta vira uma cápsula
          // pequena, em vez de uma faixa ocupando a tela toda.
          child: Center(
            child: SlideTransition(
              position: _offset,
              child: ScaleTransition(
                scale: _scale,
                child: FadeTransition(
                  opacity: _curved,
                  child: Semantics(
                    liveRegion: true,
                    child: GestureDetector(
                      onTap: _dismiss,
                      onVerticalDragEnd: (details) {
                        if ((details.primaryVelocity ?? 0) < 0) _dismiss();
                      },
                      child: Material(
                        type: MaterialType.transparency,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.sm,
                            AppSpacing.sm,
                            AppSpacing.lg,
                            AppSpacing.sm,
                          ),
                          decoration: BoxDecoration(
                            color: palette.hero,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            // No escuro o grafite quase encosta no fundo da
                            // página: é a borda clara que desenha o contorno.
                            border: Border.all(color: palette.onHero.withValues(alpha: 0.08)),
                            // Exceção deliberada ao `AppPalette.shadowMedium`,
                            // que some no tema escuro: no claro a sombra é o
                            // que descola o toast do conteúdo atrás.
                            boxShadow: const [
                              BoxShadow(color: Color(0x29000000), blurRadius: 24, offset: Offset(0, 8)),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // O tipo do aviso num círculo tingido: a cor
                              // diz "deu certo / atenção / erro" sem pintar
                              // a caixa inteira.
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.18),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(widget.kind.icon, size: 16, color: accent),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Flexible(
                                child: Text(
                                  widget.message,
                                  style: context.text.label.copyWith(color: palette.onHero),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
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
