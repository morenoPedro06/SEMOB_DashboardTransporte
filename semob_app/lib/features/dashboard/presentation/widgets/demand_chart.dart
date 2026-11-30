import 'package:flutter/material.dart';
import '../../../../core/design/app_colors.dart';
import '../../../../core/design/horizontal_scroll_area.dart';
import '../../domain/dashboard_summary.dart';

/// Gráfico de linha com 3 curvas (RF07: total, pagantes, gratuidade).
/// Widget "burro": só desenha os pontos que recebe — nenhuma leitura de
/// dado, nenhum cálculo de agregação (isso vive na ViewModel/repositório).
///
/// [onGlass] troca a paleta para tons claros, legíveis sobre o fundo
/// fotográfico, e liga os rótulos numéricos na curva "Total"
/// (`showValueLabels`) — "as barras/linhas significam quase nada sem os
/// dados", então o modo "Gráfico" do painel sempre os liga.
class DemandChart extends StatelessWidget {
  const DemandChart({
    super.key,
    required this.points,
    this.onGlass = false,
    this.showValueLabels = false,
    this.scrollable = false,
  });

  /// Celular: cada dia ganha largura mínima e o gráfico rola na horizontal.
  final bool scrollable;
  final List<DemandPoint> points;
  final bool onGlass;
  final bool showValueLabels;

  @override
  Widget build(BuildContext context) {
    final totalColor = onGlass ? AppColors.chartTotal : AppColors.chartTotal;
    final pagantesColor = onGlass ? AppColors.chartPagantes : AppColors.chartPagantes;
    final gratuidadeColor = onGlass ? AppColors.chartGratuidade : AppColors.chartGratuidade;
    final legendTextColor = onGlass ? AppColors.textPrimary : AppColors.textPrimary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: HorizontalScrollArea(
            enabled: scrollable,
            itemCount: points.length,
            pxPerItem: 44,
            child: CustomPaint(
            painter: _DemandChartPainter(
              points: points,
              totalColor: totalColor,
              pagantesColor: pagantesColor,
              gratuidadeColor: gratuidadeColor,
              axisColor: onGlass ? AppColors.border : AppColors.border,
              labelColor: onGlass ? AppColors.textMuted : AppColors.textMuted,
              valueLabelColor: onGlass ? AppColors.textPrimary : AppColors.textPrimary,
              showValueLabels: showValueLabels,
            ),
            child: const SizedBox.expand(),
          ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 20,
          runSpacing: 6,
          children: [
            _LegendItem(color: totalColor, label: 'Total', textColor: legendTextColor),
            _LegendItem(color: pagantesColor, label: 'Pagantes', textColor: legendTextColor),
            _LegendItem(color: gratuidadeColor, label: 'Gratuidade', textColor: legendTextColor),
          ],
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label, required this.textColor});

  final Color color;
  final String label;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 16, height: 3, color: color),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 13, color: textColor)),
      ],
    );
  }
}

class _DemandChartPainter extends CustomPainter {
  _DemandChartPainter({
    required this.points,
    required this.totalColor,
    required this.pagantesColor,
    required this.gratuidadeColor,
    required this.axisColor,
    required this.labelColor,
    required this.valueLabelColor,
    required this.showValueLabels,
  });

  final List<DemandPoint> points;
  final Color totalColor;
  final Color pagantesColor;
  final Color gratuidadeColor;
  final Color axisColor;
  final Color labelColor;
  final Color valueLabelColor;
  final bool showValueLabels;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    const leftPad = 36.0;
    const bottomPad = 22.0;
    const topPad = 18.0; // espaço para os rótulos numéricos não cortarem
    final maxValue = points
        .expand((p) => [p.total, p.pagantes, p.gratuidade])
        .reduce((a, b) => a > b ? a : b);
    final chartWidth = size.width - leftPad;
    final chartHeight = size.height - bottomPad - topPad;
    final stepX = points.length > 1 ? chartWidth / (points.length - 1) : 0.0;

    double yFor(double value) =>
        topPad + chartHeight - (maxValue == 0 ? 0 : value / maxValue * chartHeight);

    final axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(leftPad, topPad + chartHeight),
      Offset(size.width, topPad + chartHeight),
      axisPaint,
    );

    List<Offset> drawSeries(
      double Function(DemandPoint) select,
      Color color, {
      bool dashed = false,
      double strokeWidth = 2.5,
    }) {
      final path = Path();
      final offsets = <Offset>[];
      for (var i = 0; i < points.length; i++) {
        final x = leftPad + stepX * i;
        final y = yFor(select(points[i]));
        offsets.add(Offset(x, y));
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      if (!dashed) {
        canvas.drawPath(path, paint);
      } else {
        for (final metric in path.computeMetrics()) {
          var distance = 0.0;
          const dash = 5.0, gap = 4.0;
          while (distance < metric.length) {
            final next = (distance + dash).clamp(0, metric.length);
            canvas.drawPath(metric.extractPath(distance, next.toDouble()), paint);
            distance += dash + gap;
          }
        }
      }
      return offsets;
    }

    drawSeries((p) => p.gratuidade, gratuidadeColor, dashed: true, strokeWidth: 2);
    drawSeries((p) => p.pagantes, pagantesColor, strokeWidth: 2.5);
    final totalOffsets = drawSeries((p) => p.total, totalColor, strokeWidth: 3);

    if (showValueLabels) {
      final valueStyle = TextStyle(color: valueLabelColor, fontSize: 11, fontWeight: FontWeight.w700);
      // Para não poluir o gráfico, rotula no máximo ~6 pontos espaçados
      // uniformemente, sempre incluindo o primeiro e o último.
      final labelEvery = (points.length / 6).ceil().clamp(1, points.length).toInt();
      for (var i = 0; i < points.length; i += labelEvery) {
        final value = points[i].total;
        final tp = TextPainter(
          text: TextSpan(text: value.round().toString(), style: valueStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        final point = totalOffsets[i];
        tp.paint(canvas, Offset(point.dx - tp.width / 2, point.dy - tp.height - 4));
      }
    }

    final labelStyle = TextStyle(color: labelColor, fontSize: 11);
    // Um rótulo a cada ~34 px no máximo; sem isso, com muitos dias, o texto se sobrepõe.
    final maxLabels = (chartWidth / 34).floor().clamp(1, points.length);
    final xLabelEvery = (points.length / maxLabels).ceil().clamp(1, points.length).toInt();
    for (var i = 0; i < points.length; i += xLabelEvery) {
      final x = leftPad + stepX * i;
      final tp = TextPainter(
        text: TextSpan(text: points[i].label, style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, topPad + chartHeight + 4));
    }
  }

  @override
  bool shouldRepaint(covariant _DemandChartPainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.totalColor != totalColor ||
      oldDelegate.showValueLabels != showValueLabels;
}
