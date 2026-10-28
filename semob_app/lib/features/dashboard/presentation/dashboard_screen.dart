import 'package:flutter/material.dart';
import '../../../core/design/app_background.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/design/app_nav_bar.dart';
import '../../../core/design/glass_card.dart';
import '../../../core/design/window_size_class.dart';
import '../domain/dashboard_summary.dart';
import 'dashboard_controller.dart';
import 'widgets/dashboard_focus_panel.dart';
import 'widgets/kpi_card.dart';

/// View "burra": escuta o DashboardController e desenha. Nenhum cálculo,
/// nenhuma leitura de serviço/repositório acontece aqui.
///
/// Layout: um [AppBackground] cobre a tela inteira (foto + véu); por cima,
/// a [AppNavBar] transparente e o conteúdo em vidro (KPIs + painel único
/// de foco). O breakpoint (windowSizeClassFor) só decide COMO esse mesmo
/// conteúdo se organiza — 4 KPIs numa linha vs. grade 2x2 — nunca troca a
/// composição visual em si.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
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
                backgroundColor: Colors.transparent,
                extendBodyBehindAppBar: true,
                appBar: AppNavBar(
                  active: AppSection.dashboard,
                  compact: compact,
                  onNavigate: onNavigate,
                  trailing: IconButton(
                    tooltip: controller.isSyncing ? 'Sincronizando...' : 'Sincronizar agora',
                    icon: controller.isSyncing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.sync, color: AppColors.onGlassPrimary),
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
    final kpis = [
      KpiCard(
        label: 'Passageiros pagantes',
        value: summary.totalPagantes.toString(),
        trendLabel: summary.variacaoPassageirosPercentual == null
            ? null
            : '${summary.variacaoPassageirosPercentual!.toStringAsFixed(1)}% vs. mês anterior',
        trendPositive: (summary.variacaoPassageirosPercentual ?? 0) >= 0,
        valueFontSize: compact ? 24 : 34,
        onGlass: true,
      ),
      KpiCard(
        label: 'Cumprimento de viagens (FCV)',
        value: '${summary.fcvPercentual.toStringAsFixed(1)}%',
        valueFontSize: compact ? 24 : 34,
        onGlass: true,
      ),
      KpiCard(
        label: 'Km improdutivo',
        value: '${summary.pctKmImprodutivo.toStringAsFixed(1)}%',
        alert: summary.pctKmImprodutivo > 5.5,
        trendLabel: summary.pctKmImprodutivo > 5.5 ? 'Acima da meta (< 5,5%)' : 'Dentro da meta',
        trendPositive: summary.pctKmImprodutivo <= 5.5,
        valueFontSize: compact ? 24 : 34,
        onGlass: true,
      ),
      KpiCard(
        label: 'IPK (passageiros/km)',
        value: summary.ipk.toStringAsFixed(2),
        valueFontSize: compact ? 24 : 34,
        onGlass: true,
      ),
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.all(compact ? 16 : 32),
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
            style: const TextStyle(fontSize: 13, color: AppColors.onGlassMuted),
          ),
          SizedBox(height: compact ? 20 : 28),
          if (compact)
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.3,
              children: [for (final kpi in kpis) GlassCard(padding: EdgeInsets.zero, child: kpi)],
            )
          else
            Row(
              children: [
                for (var i = 0; i < kpis.length; i++) ...[
                  if (i > 0) const SizedBox(width: 20),
                  Expanded(child: GlassCard(padding: EdgeInsets.zero, child: kpis[i])),
                ],
              ],
            ),
          SizedBox(height: compact ? 20 : 28),
          SizedBox(
            height: compact ? 520 : 560,
            child: GlassCard(
              padding: const EdgeInsets.all(24),
              child: DashboardFocusPanel(
                focus: controller.focus,
                onFocusChanged: controller.setFocus,
                summary: summary,
                demand: demand,
                lines: lines,
                excludeWeekends: controller.excludeWeekends,
                onExcludeWeekendsChanged: controller.setExcludeWeekends,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
