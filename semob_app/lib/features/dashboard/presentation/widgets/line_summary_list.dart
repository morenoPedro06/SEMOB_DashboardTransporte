import 'package:flutter/material.dart';
import '../../../../core/design/app_colors.dart';
import '../../domain/dashboard_summary.dart';

/// RF03 — resumo por linha. Mostra só km e viagens, que é o que
/// BusLineOperationRecord de fato tem; nenhum número de passageiros por
/// linha é exibido, porque esse dado não existe no domínio.
///
/// [onGlass] troca o texto para a paleta legível sobre o fundo fotográfico
/// (ver comentário equivalente em KpiCard/DemandChart).
class LineSummaryList extends StatelessWidget {
  const LineSummaryList({super.key, required this.lines, this.onGlass = false});

  final List<LineSummaryItem> lines;
  final bool onGlass;

  @override
  Widget build(BuildContext context) {
    final titleColor = onGlass ? AppColors.onGlassPrimary : AppColors.textPrimary;
    final mutedColor = onGlass ? AppColors.onGlassMuted : AppColors.textMuted;
    final dividerColor = onGlass ? AppColors.glassBorder : AppColors.border;

    if (lines.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text(
          'Nenhuma linha sincronizada para o período selecionado.',
          style: TextStyle(color: mutedColor, fontSize: 13),
        ),
      );
    }
    return Column(
      children: [
        for (final line in lines)
          Container(
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: dividerColor))),
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    line.nomeLinha,
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: titleColor),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  '${line.viagensTotal} viagens · ${line.kmTotal.toStringAsFixed(1)} km',
                  style: TextStyle(fontSize: 13, color: mutedColor),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
