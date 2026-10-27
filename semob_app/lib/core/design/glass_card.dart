import 'dart:ui';
import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Painel com efeito de vidro fosco (glassmorphism), para uso sobre
/// [AppBackground]. Encapsula a receita ClipRRect + BackdropFilter +
/// Container translúcido num único lugar, para não repeti-la em cada
/// tela/cartão que precisar dela.
///
/// [BackdropFilter] tem custo de composição por frame — por isso este
/// widget nunca deve ser instanciado dentro de uma lista rolável longa;
/// nas telas atuais ele aparece em quantidade fixa e pequena (cartões de
/// KPI, um painel principal), o que é seguro.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = 16,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: AppColors.glassFill,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(color: AppColors.glassBorder),
            boxShadow: const [
              BoxShadow(color: AppColors.glassShadow, blurRadius: 32, offset: Offset(0, 8)),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
