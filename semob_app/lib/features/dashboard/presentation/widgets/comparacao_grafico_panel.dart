import 'package:flutter/material.dart';
import '../../../../core/design/app_colors.dart';

class ComparacaoGraficoPanel extends StatelessWidget {
  const ComparacaoGraficoPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Gráfico de %placeholder%',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontSize: 18,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Expanded(
          child: Image.asset(
            'assets/branding/BackgroundPrefeitura.jpg',
          ),
        ),
      ],
    );
  }
}