/// Paleta institucional da Prefeitura de São Caetano do Sul (SEMOB).
///
/// Centralizar aqui evita cores "mágicas" espalhadas pelos widgets —
/// qualquer ajuste de identidade visual muda em um único lugar.
///
/// Duas famílias de cor convivem aqui: a família "on-surface" (texto e
/// gráficos sobre fundo branco, Material puro) e a família "on-glass"
/// (texto e gráficos sobre o fundo fotográfico, usada pelos cartões
/// glassmorphism). Nunca misturar as duas num mesmo widget.
library;

import 'package:flutter/material.dart';

abstract final class AppColors {
  static const primary = Color(0xFF1F4FA0);
  static const heroOverlayStart = Color(0xE6091022); // navy translúcido
  static const heroOverlayEnd = Color(0xE4091022);
  static const background = Color(0xFFF6F7FA);
  static const surface = Color(0xFFFFFFFF);
  static const border = Color(0xFFE3E7ED);
  static const textPrimary = Color(0xFF17212C);
  static const textMuted = Color(0xFF5B6B7C);
  static const positive = Color(0xFF3E7A5C);
  static const warning = Color(0xFFD79A3C);
  static const warningText = Color(0xFF9A6A1C);
  static const chartTotal = primary;
  static const chartPagantes = Color(0xFF2B7A78);
  static const chartGratuidade = Color(0xFFC77D23);

  // --- Fundo fotográfico em tela cheia (AppBackground) ---
  static const backdropOverlayTop = Color(0xD7091022);
  static const backdropOverlayMid = Color(0xB3091022);
  static const backdropOverlayBottom = Color(0xD1091022);

  // --- Glassmorphism (GlassCard e widgets que vivem sobre ela) ---
  static const glassFill = Color(0x24FFFFFF); // branco a 14%
  static const glassBorder = Color(0x59FFFFFF); // branco a 35%
  static const glassShadow = Color(0x40091022);
  static const onGlassPrimary = Colors.white;
  static const onGlassMuted = Color(0xBFFFFFFF); // branco a 75%
  static const onGlassFaint = Color(0x80FFFFFF); // branco a 50%
  static const onGlassPositive = Color(0xFF9FE8BE);
  static const onGlassWarning = Color(0xFFFFD38A);
  static const onGlassWarningStrong = Color(0xFFFFB155);

  // Série de gráficos sobre vidro — tons claros com luminosidade distinta
  // entre si (nunca só matiz), para diferenciação sem depender de cor.
  static const chartOnGlassTotal = Color(0xFF8FB8FF);
  static const chartOnGlassPagantes = Color(0xFF6FD9D4);
  static const chartOnGlassGratuidade = Color(0xFFF2B573);
}
