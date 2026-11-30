
import 'package:flutter/material.dart';
import '../../../../core/design/app_colors.dart';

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
    this.muted = false,
    this.compact = false,
  });

  final String label;
  final String value;
  final String? trendLabel;
  final bool trendPositive;
  final bool alert;
  final double valueFontSize;
  final bool onGlass;

  /// Sem dados para este indicador: texto da tendência em cinza neutro.
  final bool muted;

  /// Celular: menos padding e rótulo menor, para caber em tela estreita.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final valueColor = const Color(0xFF111111);
    final labelColor = const Color(0xFF333333);

    return Container(
      width: double.infinity,
      height: 150,
      padding: EdgeInsets.all(compact ? 14 : 20),
      decoration: BoxDecoration(
        color: const Color(0xFFDCDCDC),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: alert
              ? AppColors.warning
              : const Color(0xFFD0D0D0),
          width: alert ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w600,
              letterSpacing: compact ? 0.3 : 0.5,
              color: labelColor,
            ),
          ),
          const SizedBox(height: 8),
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
            const SizedBox(height: 5),
            Row(
              children: [
                if (alert)
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                  ),
                Flexible(
                  child: Text(
                    trendLabel!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          alert ? FontWeight.w600 : FontWeight.w400,
                      color: muted
                          ? AppColors.textMuted
                          : alert
                          ? Colors.red.shade800
                          : trendPositive
                              ? Colors.green.shade800
                              : Colors.red.shade800,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
