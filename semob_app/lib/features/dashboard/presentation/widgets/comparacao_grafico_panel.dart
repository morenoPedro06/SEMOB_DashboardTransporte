import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/design/app_colors.dart';
import '../comparacao_controller.dart';
import 'comparacao_chart.dart';

/// Resumo (total A, total B, variação), legenda e gráfico da comparação.
class ComparacaoGraficoPanel extends StatelessWidget {
  const ComparacaoGraficoPanel({
    super.key,
    required this.controller,
    this.compact = false,
  });

  final ComparacaoController controller;

  /// Celular: o painel cresce com o conteúdo e o gráfico tem altura própria,
  /// em vez de dividir uma altura fixa com os totais (que o espremia).
  final bool compact;

  static const _compactChartHeight = 300.0;

  Widget _fill(Widget child) => compact
      ? SizedBox(height: _compactChartHeight, child: child)
      : Expanded(child: child);

  static const colorA = AppColors.chartOnGlassTotal;
  static const colorB = AppColors.chartOnGlassGratuidade;

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.decimalPattern('pt_BR');
    final variation = controller.variation;
    final sign = (variation ?? 0) >= 0 ? '+' : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
      children: [
        Text(
          '${controller.metric.label}: ${controller.labelA} × ${controller.labelB}',
          style: const TextStyle(
            fontFamily: 'Lexend',
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: compact ? 24 : 32,
          runSpacing: 10,
          children: [
            _Stat(
              color: colorA,
              label: controller.labelA,
              value: fmt.format(controller.totalA.round()),
              subtitle: 'média ${fmt.format(controller.averageA.round())}/dia · ${controller.periodA}',
            ),
            _Stat(
              color: colorB,
              label: controller.labelB,
              value: fmt.format(controller.totalB.round()),
              subtitle: 'média ${fmt.format(controller.averageB.round())}/dia · ${controller.periodB}',
            ),
            _Stat(
              label: 'Variação da média diária (B vs. A)',
              value: variation == null
                  ? '—'
                  : '$sign${variation.toStringAsFixed(1).replaceAll('.', ',')}%',
              valueColor: variation == null
                  ? AppColors.textMuted
                  : variation >= 0
                      ? const Color(0xFF2E7D32)
                      : const Color(0xFFB3261E),
            ),
          ],
        ),
        if (controller.metricHasData &&
            controller.monthAHasData &&
            controller.monthBHasData &&
            controller.periodsDiffer)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Text(
              'Atenção: os meses cobrem períodos diferentes. A variação compara a '
              'média diária, não o total.',
              style: TextStyle(fontSize: 12, color: Color(0xFF9A6A1C)),
            ),
          ),
        if (controller.metricHasData && !(controller.monthAHasData && controller.monthBHasData))
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              'Sem dados de ${controller.metric.label.toLowerCase()} em '
              '${controller.monthAHasData ? controller.labelB : controller.labelA}; '
              'por isso não há variação.',
              style: const TextStyle(fontSize: 12, color: Color(0xFF9A6A1C)),
            ),
          ),
        const SizedBox(height: 16),
        if (!controller.metricHasData)
          _fill(
            Center(
              child: Text(
                'Há dados de ${controller.metric.label.toLowerCase()} em menos de dois meses.\n'
                'Importe os relatórios que faltam ou escolha outro indicador.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textMuted),
              ),
            ),
          )
        else
          _fill(
            ComparacaoChart(
              seriesA: controller.seriesA,
              seriesB: controller.seriesB,
              kind: controller.chart,
              colorA: colorA,
              colorB: colorB,
              scrollable: compact,
            ),
          ),
        const SizedBox(height: 8),
        if (controller.metricHasData)
        const Center(
          child: Text(
            'Dia do mês',
            style: TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    this.color,
    this.valueColor,
    this.subtitle,
  });

  final String? subtitle;
  final String label;
  final String value;
  final Color? color;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (color != null)
              Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(right: 6),
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Lexend',
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
        if (subtitle != null)
          Text(
            subtitle!,
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
      ],
    );
  }
}
