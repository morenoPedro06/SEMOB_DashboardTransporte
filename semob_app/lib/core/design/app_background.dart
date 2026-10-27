import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Fundo institucional em tela cheia: a foto da Prefeitura cobrindo todo o
/// viewport, com um véu navy em gradiente por cima para garantir contraste
/// de leitura ao conteúdo (texto branco, cartões em vidro) desenhado acima
/// dela. É a base compartilhada pelas 3 telas que adotam o padrão visual
/// "glass sobre foto": Dashboard, Comparação e Importação.
///
/// Widget "burro": só empilha imagem + véu + [child]. Nenhuma lógica mora
/// aqui.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const Image(
          image: AssetImage('assets/branding/BackgroundPrefeitura.jpg'),
          fit: BoxFit.cover,
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.backdropOverlayTop,
                AppColors.backdropOverlayMid,
                AppColors.backdropOverlayBottom,
              ],
              stops: [0.0, 0.45, 1.0],
            ),
          ),
        ),
        child,
      ],
    );
  }
}
