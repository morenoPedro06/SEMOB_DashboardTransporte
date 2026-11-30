import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/design/app_colors.dart';
import '../../../../core/design/horizontal_scroll_area.dart';
import '../comparacao_controller.dart';

/// Gráfico de dois meses lado a lado por dia do mês (barras ou linhas).
/// Widget "burro": só desenha as séries que recebe.
class ComparacaoChart extends StatelessWidget {
  const ComparacaoChart({
    super.key,
    required this.seriesA,
    required this.seriesB,
    required this.kind,
    required this.colorA,
    required this.colorB,
    this.scrollable = false,
  });

  /// Celular: cada dia do mês ganha largura mínima e o gráfico rola de lado.
  final bool scrollable;
  final Map<int, double> seriesA;
  final Map<int, double> seriesB;
  final CompareChartKind kind;
  final Color colorA;
  final Color colorB;

  @override
  Widget build(BuildContext context) {
    final days = [...seriesA.keys, ...seriesB.keys];
    final lastDay = days.isEmpty ? 0 : days.reduce(math.max);
    return Semantics(
      label: 'Gráfico comparando dois meses por dia',
      child: HorizontalScrollArea(
        enabled: scrollable,
        itemCount: lastDay,
        pxPerItem: 34,
        child: CustomPaint(
          size: Size.infinite,
          painter: _ChartPainter(seriesA, seriesB, kind, colorA, colorB),
        ),
      ),
    );
  }
}

String compactNumber(double v) {
  if (v >= 1e6) return '${(v / 1e6).toStringAsFixed(1)} mi';
  if (v >= 1e3) return '${(v / 1e3).toStringAsFixed(0)} mil';
  return v.toStringAsFixed(0);
}

class _ChartPainter extends CustomPainter {
  _ChartPainter(this.a, this.b, this.kind, this.colorA, this.colorB);

  final Map<int, double> a;
  final Map<int, double> b;
  final CompareChartKind kind;
  final Color colorA;
  final Color colorB;

  static const _left = 52.0;
  static const _bottom = 24.0;
  static const _top = 8.0;

  @override
  void paint(Canvas canvas, Size size) {
    final plot = Rect.fromLTRB(_left, _top, size.width - 8, size.height - _bottom);
    if (plot.width <= 0 || plot.height <= 0) return;

    final maxDay = math.max(
      28,
      [...a.keys, ...b.keys].fold<int>(0, math.max),
    );
    final rawMax = [...a.values, ...b.values].fold<double>(0, math.max);
    final maxY = _niceCeil(rawMax <= 0 ? 1 : rawMax);

    final grid = Paint()
      ..color = const Color(0x22000000)
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = plot.bottom - plot.height * i / 4;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
      _text(canvas, compactNumber(maxY * i / 4), Offset(plot.left - 6, y),
          alignRight: true);
    }

    final slot = plot.width / maxDay;
    double xOf(int day) => plot.left + slot * (day - 0.5);
    double yOf(double v) => plot.bottom - plot.height * (v / maxY);

    for (var d = 1; d <= maxDay; d++) {
      if (d == 1 || d % 5 == 0) {
        _text(canvas, '$d', Offset(xOf(d), plot.bottom + 12), center: true);
      }
    }

    if (kind == CompareChartKind.barras) {
      final barW = math.max(2.0, slot * 0.36);
      for (final e in a.entries) {
        _bar(canvas, xOf(e.key) - barW, barW, yOf(e.value), plot.bottom, colorA);
      }
      for (final e in b.entries) {
        _bar(canvas, xOf(e.key), barW, yOf(e.value), plot.bottom, colorB);
      }
    } else {
      _line(canvas, a, xOf, yOf, colorA);
      _line(canvas, b, xOf, yOf, colorB);
    }
  }

  void _bar(Canvas c, double x, double w, double top, double bottom, Color color) {
    c.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTRB(x, top, x + w, bottom),
        topLeft: const Radius.circular(2),
        topRight: const Radius.circular(2),
      ),
      Paint()..color = color,
    );
  }

  void _line(Canvas c, Map<int, double> s, double Function(int) xOf,
      double Function(double) yOf, Color color) {
    final days = s.keys.toList()..sort();
    if (days.isEmpty) return;
    final path = Path();
    for (var i = 0; i < days.length; i++) {
      final p = Offset(xOf(days[i]), yOf(s[days[i]]!));
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    c.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    final dot = Paint()..color = color;
    for (final d in days) {
      c.drawCircle(Offset(xOf(d), yOf(s[d]!)), 3, dot);
    }
  }

  void _text(Canvas c, String t, Offset at,
      {bool alignRight = false, bool center = false}) {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final double dx = alignRight ? -tp.width : (center ? -tp.width / 2 : 0.0);
    tp.paint(c, at + Offset(dx, -tp.height / 2));
  }

  /// Arredonda para cima num valor "redondo" (1, 2, 5 × 10^n).
  double _niceCeil(double v) {
    final exp = math.pow(10, (math.log(v) / math.ln10).floor()).toDouble();
    final f = v / exp;
    final nice = f <= 1 ? 1 : f <= 2 ? 2 : f <= 5 ? 5 : 10;
    return nice * exp;
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.a != a || old.b != b || old.kind != kind;
}
