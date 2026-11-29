import 'package:flutter/material.dart';

import '../../../../core/design/app_colors.dart';
import '../../../../core/design/month_label.dart';
import '../comparacao_controller.dart';

/// Barra de filtros da comparação: o que comparar, quais meses, como
/// desenhar e baixar. Agrupa tudo o que muda o gráfico num só lugar.
class ComparacaoConfigPanel extends StatelessWidget {
  const ComparacaoConfigPanel({
    super.key,
    required this.controller,
    required this.onDownload,
  });

  final ComparacaoController controller;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        _field(
          'Indicador',
          220,
          _dropdown<CompareMetric>(
            value: controller.metric,
            items: CompareMetric.values,
            label: (m) => m.label,
            onChanged: controller.setMetric,
          ),
        ),
        _field(
          'Mês A',
          130,
          _dropdown<String>(
            value: controller.monthA!,
            items: controller.monthOptions,
            label: monthLabelPtBr,
            onChanged: controller.setMonthA,
          ),
        ),
        _field(
          'Mês B',
          130,
          _dropdown<String>(
            value: controller.monthB!,
            items: controller.monthOptions,
            label: monthLabelPtBr,
            onChanged: controller.setMonthB,
          ),
        ),
        _field(
          'Gráfico',
          200,
          SegmentedButton<CompareChartKind>(
            showSelectedIcon: false,
            segments: [
              for (final k in CompareChartKind.values)
                ButtonSegment(value: k, label: Text(k.label)),
            ],
            selected: {controller.chart},
            onSelectionChanged: (s) => controller.setChart(s.first),
          ),
        ),
        SizedBox(
          height: 48,
          child: FilledButton.icon(
            onPressed: onDownload,
            icon: const Icon(Icons.download_rounded, size: 20),
            label: const Text('Baixar CSV'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF405E9D),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _field(String title, double width, Widget child) => SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontFamily: 'Lexend',
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 6),
            child,
          ],
        ),
      );

  Widget _dropdown<T>({
    required T value,
    required List<T> items,
    required String Function(T) label,
    required ValueChanged<T> onChanged,
  }) {
    return DropdownButtonFormField<T>(
      key: ValueKey('$T-$value'),
      initialValue: value,
      isExpanded: true,
      dropdownColor: Colors.white,
      style: const TextStyle(fontSize: 14, color: Colors.black87),
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      items: [
        for (final i in items)
          DropdownMenuItem(value: i, child: Text(label(i))),
      ],
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}
