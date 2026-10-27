/// Classes de tamanho de janela (Material 3), usadas para decidir LAYOUT
/// por espaço disponível — nunca por `Platform.isX`. Assim o mesmo código
/// serve TV, desktop, tablet e celular: https://m3.material.io/foundations/layout
library;

enum WindowSizeClass { compact, medium, expanded, large, extraLarge }

WindowSizeClass windowSizeClassFor(double width) => switch (width) {
      < 600 => WindowSizeClass.compact,
      < 840 => WindowSizeClass.medium,
      < 1200 => WindowSizeClass.expanded,
      < 1600 => WindowSizeClass.large,
      _ => WindowSizeClass.extraLarge,
    };

extension WindowSizeClassX on WindowSizeClass {
  /// Compact = celular em retrato. Tudo acima é tratado como o layout
  /// "painel largo" (desktop e TV), que é onde o RNF02 (leitura em 5s,
  /// sem scroll) se aplica.
  bool get isCompact => this == WindowSizeClass.compact;
}
