import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Dá ao [child] (um gráfico) uma largura mínima proporcional à quantidade de
/// itens e deixa o conjunto rolar na horizontal quando não cabe na tela.
///
/// Serve para o celular: em vez de espremer 30 dias em ~300 px (rótulos
/// sobrepostos, curvas distorcidas), o gráfico mantém o espaçamento por dia e
/// o usuário desliza para ver o período inteiro. Se tudo já cabe, devolve o
/// [child] sem alteração. Precisa de altura limitada (Expanded/SizedBox).
class HorizontalScrollArea extends StatelessWidget {
  const HorizontalScrollArea({
    super.key,
    required this.itemCount,
    required this.pxPerItem,
    required this.child,
    this.enabled = true,
  });

  /// Quantidade de pontos/dias que o gráfico desenha.
  final int itemCount;

  /// Largura mínima, em pixels lógicos, reservada para cada item.
  final double pxPerItem;

  final Widget child;

  /// Desliga o comportamento (desktop/TV) sem mudar a árvore de quem chama.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    return LayoutBuilder(
      builder: (context, constraints) {
        final needed = itemCount * pxPerItem;
        if (needed <= constraints.maxWidth) return child;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: needed,
                  height: constraints.maxHeight - _hintHeight,
                  child: child,
                ),
              ),
            ),
            const SizedBox(
              height: _hintHeight,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Deslize para o lado para ver todo o período →',
                  style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  static const _hintHeight = 20.0;
}
