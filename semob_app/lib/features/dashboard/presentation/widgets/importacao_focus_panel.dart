import 'package:flutter/material.dart';
import '../../../../core/design/app_colors.dart';

/// O painel único de vidro que concentra "Demanda de passageiros" e "Por
/// linha" (antes dois cartões Material separados). O usuário alterna qual
/// das duas visões quer ver através do toggle no cabeçalho — os dados são
/// os mesmos, lidos uma única vez pela ViewModel (DashboardController).
class ImportacaoFocusPanel extends StatelessWidget {
  const ImportacaoFocusPanel({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.max,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Expanded(
              child: Text(
                'Adicione o arquivo HTML aqui',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontWeight: FontWeight.w700,
                  fontSize: 30,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Expanded(
              child: Text(
                '+',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Lexend',
                  fontWeight: FontWeight.w700,
                  fontSize: 100,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}