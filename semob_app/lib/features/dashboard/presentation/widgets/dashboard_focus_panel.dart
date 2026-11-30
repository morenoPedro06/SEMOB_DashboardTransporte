import 'package:flutter/material.dart';
import '../../../../core/design/app_colors.dart';
import '../../domain/dashboard_summary.dart';
import '../dashboard_controller.dart';
import 'demand_chart.dart';
import 'line_summary_list.dart';

/// O painel único de vidro que concentra "Demanda de passageiros" e "Por
/// linha" (antes dois cartões Material separados). O usuário alterna qual
/// das duas visões quer ver através do toggle no cabeçalho — os dados são
/// os mesmos, lidos uma única vez pela ViewModel (DashboardController).
class DashboardFocusPanel extends StatelessWidget {
  const DashboardFocusPanel({
    super.key,
    required this.focus,
    required this.onFocusChanged,
    required this.summary,
    required this.demand,
    required this.lines,
    required this.excludeWeekends,
    required this.onExcludeWeekendsChanged,
    this.compact = false,
  });

  /// Celular: cabeçalho e estatísticas empilhados em vez de lado a lado.
  final bool compact;
  final DashboardFocus focus;
  final ValueChanged<DashboardFocus> onFocusChanged;
  final DashboardSummary summary;
  final List<DemandPoint> demand;
  final List<LineSummaryItem> lines;
  final bool excludeWeekends;
  final ValueChanged<bool> onExcludeWeekendsChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _Header(compact: compact, focus: focus, onFocusChanged: onFocusChanged),
        const SizedBox(height: 18),
        if (focus == DashboardFocus.grafico)
          Expanded(
            child: _GraficoView(
              compact: compact,
              summary: summary,
              demand: demand,
              excludeWeekends: excludeWeekends,
              onExcludeWeekendsChanged: onExcludeWeekendsChanged,
            ),
          )
        else
          Expanded(child: SingleChildScrollView(child: LineSummaryList(lines: lines, onGlass: true))),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.compact,
    required this.focus,
    required this.onFocusChanged,
  });

  final bool compact;
  final DashboardFocus focus;
  final ValueChanged<DashboardFocus> onFocusChanged;

  @override
  Widget build(BuildContext context) {
    const title = Text(
      'Demanda e desempenho por linha',
      style: TextStyle(
        fontFamily: 'Lexend',
        fontWeight: FontWeight.w700,
        fontSize: 17,
        color: AppColors.textPrimary,
      ),
    );
    final toggle = _FocusToggle(focus: focus, onChanged: onFocusChanged);
    if (compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [title, const SizedBox(height: 12), toggle],
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [const Expanded(child: title), toggle],
    );
  }
}

class _FocusToggle extends StatelessWidget {
  const _FocusToggle({required this.focus, required this.onChanged});

  final DashboardFocus focus;
  final ValueChanged<DashboardFocus> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _FocusButton(
            icon: Icons.show_chart_rounded,
            label: 'Gráfico',
            selected: focus == DashboardFocus.grafico,
            onTap: () => onChanged(DashboardFocus.grafico),
          ),
          _FocusButton(
            icon: Icons.table_rows_rounded,
            label: 'Por linha',
            selected: focus == DashboardFocus.porLinha,
            onTap: () => onChanged(DashboardFocus.porLinha),
          ),
        ],
      ),
    );
  }
}

class _FocusButton extends StatelessWidget {
  const _FocusButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFFFFF) : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: AppColors.textPrimary),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GraficoView extends StatelessWidget {
  const _GraficoView({
    required this.compact,
    required this.summary,
    required this.demand,
    required this.excludeWeekends,
    required this.onExcludeWeekendsChanged,
  });

  final bool compact;
  final DashboardSummary summary;
  final List<DemandPoint> demand;
  final bool excludeWeekends;
  final ValueChanged<bool> onExcludeWeekendsChanged;

  @override
  Widget build(BuildContext context) {
    final weekendSwitch = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Switch(value: excludeWeekends, onChanged: onExcludeWeekendsChanged),
        const Text('Sem fins de semana', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: _StatChip(compact: compact, label: 'Total', value: summary.totalPassageiros, color: AppColors.chartOnGlassTotal)),
            SizedBox(width: compact ? 8 : 12),
            Expanded(child: _StatChip(compact: compact, label: 'Pagantes', value: summary.totalPagantes, color: AppColors.chartOnGlassPagantes)),
            SizedBox(width: compact ? 8 : 12),
            Expanded(child: _StatChip(compact: compact, label: 'Gratuidade', value: summary.gratuidades, color: AppColors.chartOnGlassGratuidade)),
            if (!compact) ...[const SizedBox(width: 12), weekendSwitch],
          ],
        ),
        if (compact) weekendSwitch,
        const SizedBox(height: 16),
        Expanded(
          child: DemandChart(
            points: demand,
            onGlass: true,
            showValueLabels: true,
            scrollable: compact,
          ),
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.compact,
    required this.label,
    required this.value,
    required this.color,
  });

  final bool compact;
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textMuted, letterSpacing: 0.4)),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          value.toString(),
          style: TextStyle(
            fontFamily: 'Lexend',
            fontWeight: FontWeight.w700,
            fontSize: compact ? 18 : 22,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
