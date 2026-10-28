import 'package:flutter/material.dart';
import '../../../../core/design/app_colors.dart';

/// Cartão de indicador (RF04/05/06/13). Widget puro — não formata nem
/// calcula nada; recebe strings já prontas da View/Notifier.
///
/// [onGlass] alterna entre o estilo "cartão branco" (Material puro, usado
/// fora do fundo fotográfico) e o estilo "vidro" (texto branco, fundo
/// translúcido, usado sobre [AppBackground]). A estrutura e o
/// posicionamento do conteúdo são os mesmos nos dois casos — só a paleta
/// muda — por isso é um parâmetro, e não um widget duplicado.
class KpiCard extends StatelessWidget {
  const KpiCard({
    super.key,
    required this.label,
    required this.value,
    this.trendLabel,
    this.trendPositive = true,
    this.alert = false,
    this.valueFontSize = 34,
    this.onGlass = false,
  });

  final String label;
  final String value;
  final String? trendLabel;
  final bool trendPositive;
  final bool alert;
  final double valueFontSize;
  final bool onGlass;

  @override
  Widget build(BuildContext context) {
    final labelColor = onGlass ? AppColors.onGlassMuted : AppColors.textMuted;
    final valueColor = onGlass ? AppColors.onGlassPrimary : AppColors.textPrimary;
    final warningColor = onGlass ? AppColors.onGlassWarningStrong : AppColors.warning;
    final warningTextColor = onGlass ? AppColors.onGlassWarning : AppColors.warningText;
    final positiveColor = onGlass ? AppColors.onGlassPositive : AppColors.positive;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
            color: labelColor,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Lexend',
            fontWeight: FontWeight.w700,
            fontSize: valueFontSize,
            color: valueColor,
          ),
        ),
        if (trendLabel != null) ...[
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (alert)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(color: warningColor, shape: BoxShape.circle),
                ),
              Flexible(
                child: Text(
                  trendLabel!,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: alert ? FontWeight.w600 : FontWeight.w400,
                    color: alert ? warningTextColor : (trendPositive ? positiveColor : warningTextColor),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );

    if (onGlass) {
      // O fundo translúcido já vem do GlassCard que envolve este widget
      // (ver DashboardScreen) — aqui só o conteúdo, sem decoração própria,
      // para não desenhar dois vidros empilhados.
      return Padding(padding: const EdgeInsets.all(18), child: content);
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: alert ? AppColors.warning : AppColors.border,
          width: alert ? 2 : 1,
        ),
      ),
      child: content,
    );
  }
}
