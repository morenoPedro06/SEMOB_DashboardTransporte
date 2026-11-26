import 'package:flutter/material.dart';

import '../../../core/design/app_background.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/design/app_nav_bar.dart';
import '../../../core/design/glass_card.dart';
import '../../../core/design/window_size_class.dart';
import '../domain/dashboard_summary.dart';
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
class ComparacaoScreen extends StatelessWidget {
  const ComparacaoScreen({
    super.key,
    required this.controller,
    required this.onNavigate,
  });

  final DashboardController controller;
  final ValueChanged<AppSection> onNavigate;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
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
                appBar: AppNavBar(
                  active: AppSection.importacao,
                  compact: compact,
                  onNavigate: onNavigate,
                  trailing: IconButton(
                    tooltip: controller.isSyncing
                        ? 'Sincronizando...'
                        : 'Sincronizar agora',
                    icon: controller.isSyncing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.sync, color: Colors.white),
                    onPressed: controller.isSyncing ? null : controller.sync,
                  ),
                ),
                body: SafeArea(
                  child: _DashboardBody(
                    compact: compact,
                    summary: summary,
                    demand: demand,
                    lines: lines,
                    controller: controller,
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
  });

  final bool compact;
  final DashboardSummary summary;
  final List<DemandPoint> demand;
  final List<LineSummaryItem> lines;
  final DashboardController controller;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(compact ? 16 : 24),
      child: Column(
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 6,
                child: Column(
                  children: [
                    SizedBox(
                      height: compact ? 520 : 630,
                      child: GlassCard(
                        padding: const EdgeInsets.all(24),
                        child: ImportacaoFocusPanel(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    SizedBox(
                      height: compact ? 520 : 630,
                      child: GlassCard(
                        padding: const EdgeInsets.all(24),
                        child: const Center(
                          child: Text('Conteúdo da segunda coluna'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
