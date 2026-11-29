import 'package:flutter/material.dart';
import '../../../core/design/app_background.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/design/app_nav_bar.dart';
import '../../../core/design/presentation_mode.dart';
import '../../../core/design/glass_card.dart';
import '../../../core/design/window_size_class.dart';
import '../domain/dashboard_summary.dart';
import '../../../application/ingestion/import_controller.dart';
import 'dashboard_controller.dart';
import 'widgets/importacao_focus_panel.dart';

/// View "burra": escuta o DashboardController e desenha. Nenhum cálculo,
/// nenhuma leitura de serviço/repositório acontece aqui.
///
/// Layout: um [AppBackground] cobre a tela inteira (foto + véu); por cima,
/// a [AppNavBar] transparente e o conteúdo em vidro (KPIs + painel único
/// de foco). O breakpoint (windowSizeClassFor) só decide COMO esse mesmo
/// conteúdo se organiza — 4 KPIs numa linha vs. grade 2x2 — nunca troca a
/// composição visual em si.
class ImportacaoScreen extends StatelessWidget {
  const ImportacaoScreen({
    super.key,
    required this.controller,
    required this.importController,
    required this.onNavigate,
    this.onLogout,
    required this.presentation,
  });

  final DashboardController controller;
  final ImportController importController;
  final ValueChanged<AppSection> onNavigate;
  final VoidCallback? onLogout;
  final PresentationController presentation;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([controller, presentation]),
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final compact = windowSizeClassFor(constraints.maxWidth).isCompact;
            final summary = controller.summary;
            final demand = controller.demand;
            final lines = controller.lines;

            return AppBackground(
              child: Scaffold(
                backgroundColor: Colors.white,
                extendBodyBehindAppBar: true,
                appBar: presentation.active ? null : AppNavBar(
                  active: AppSection.importacao,
                  compact: compact,
                  onNavigate: onNavigate,
                  onLogout: onLogout,
                  onPresent: presentation.toggle,
                  trailing: IconButton(
                    tooltip: controller.isSyncing ? 'Sincronizando...' : 'Sincronizar agora',
                    icon: controller.isSyncing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.sync, color: Colors.white),
                    onPressed: controller.isSyncing ? null : controller.syncWithFeedback,
                  ),
                ),
                body: PresentationShell(
                  controller: presentation,
                  child: SafeArea(
                  child: _DashboardBody(
                    compact: compact,
                    summary: summary,
                    demand: demand,
                    lines: lines,
                    controller: controller,
                    importController: importController,
                  ),
                ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _DashboardBody extends StatelessWidget {
  const _DashboardBody({
    required this.compact,
    required this.summary,
    required this.demand,
    required this.lines,
    required this.controller,
    required this.importController,
  });

  final bool compact;
  final DashboardSummary summary;
  final List<DemandPoint> demand;
  final List<LineSummaryItem> lines;
  final DashboardController controller;
  final ImportController importController;

  @override
  Widget build(BuildContext context) {
    final scroll =
        compact || MediaQuery.sizeOf(context).height < _minHeightNoScroll;
    final content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Painel de Monitoramento — Transporte Coletivo',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontWeight: FontWeight.w700,
              fontSize: compact ? 20 : 28,
              color: AppColors.onGlassPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Secretaria de Mobilidade Urbana · ${controller.syncStatusMessage}',
            style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
          if (compact)
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.55,
            )
          else
          SizedBox(height: compact ? 20 : 28),
          _PanelSlot(
            compact: scroll,
            compactHeight: compact ? 520 : 560,
            child: GlassCard(
              padding: const EdgeInsets.all(24),
              child: ImportacaoFocusPanel(
                controller: importController,
              ),
            ),
          ),
        ],
    );
    final padding = EdgeInsets.all(compact ? 16 : 24);
    // Desktop/TV: tudo cabe na tela, sem rolagem; o painel ocupa o que sobra.
    return scroll
        ? SingleChildScrollView(padding: padding, child: content)
        : Padding(padding: padding, child: content);
  }
}

/// Altura mínima da janela para o layout desktop sem rolagem. Abaixo disso o
/// painel ficaria espremido, então a página volta a rolar.
const _minHeightNoScroll = 760.0;

/// No celular o painel tem altura fixa (a página rola); no desktop ele
/// preenche o espaço restante da tela.
class _PanelSlot extends StatelessWidget {
  const _PanelSlot({
    required this.compact,
    required this.compactHeight,
    required this.child,
  });

  final bool compact;
  final double compactHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) => compact
      ? SizedBox(height: compactHeight, child: child)
      : Expanded(child: child);
}
