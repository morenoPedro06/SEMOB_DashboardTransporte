import 'package:flutter/material.dart';
import 'app_colors.dart';

/// As 3 telas navegáveis a partir da barra transparente. Usado tanto para
/// destacar a seção ativa quanto para disparar a navegação.
enum AppSection { dashboard, comparacao, importacao }

/// Barra de navegação transparente com o brasão de São Caetano do Sul,
/// compartilhada pelas 3 telas que usam o padrão "glass sobre foto"
/// (Dashboard, Comparação, Importação). Substitui o antigo
/// `DashboardAppBar`, que só existia no Dashboard — agora a mesma barra
/// aparece em todas as telas, mudando apenas qual ícone está ativo e o
/// que vai em [trailing].
class AppNavBar extends StatelessWidget implements PreferredSizeWidget {
  const AppNavBar({
    super.key,
    required this.active,
    this.compact = false,
    this.onNavigate,
    this.trailing,
  });

  final AppSection active;
  final bool compact;
  final ValueChanged<AppSection>? onNavigate;
  final Widget? trailing;

  static const _heightCompact = 56.0;
  static const _height = 68.0;

  @override
  Size get preferredSize => Size.fromHeight(compact ? _heightCompact : _height);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: preferredSize.height,
      padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 32),
      child: Row(
        children: [
          Image.asset(
            'assets/branding/brasao_scs.png',
            height: compact ? 30 : 38,
            semanticLabel: 'Brasão de São Caetano do Sul',
          ),
          if (!compact) ...[
            const SizedBox(width: 12),
            const Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SÃO CAETANO DO SUL',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: AppColors.onGlassPrimary,
                    letterSpacing: 0.2,
                  ),
                ),
                Text(
                  'PREFEITURA MUNICIPAL',
                  style: TextStyle(fontSize: 10.5, color: AppColors.onGlassMuted, letterSpacing: 0.3),
                ),
              ],
            ),
          ],
          const Spacer(),
          _NavIcon(
            icon: Icons.space_dashboard_outlined,
            tooltip: 'Painel',
            active: active == AppSection.dashboard,
            onTap: () => onNavigate?.call(AppSection.dashboard),
          ),
          _NavIcon(
            icon: Icons.bar_chart_rounded,
            tooltip: 'Comparativo entre meses',
            active: active == AppSection.comparacao,
            onTap: () => onNavigate?.call(AppSection.comparacao),
          ),
          _NavIcon(
            icon: Icons.upload_file_outlined,
            tooltip: 'Importar arquivos',
            active: active == AppSection.importacao,
            onTap: () => onNavigate?.call(AppSection.importacao),
          ),
          if (trailing != null) ...[const SizedBox(width: 4), trailing!],
        ],
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  const _NavIcon({
    required this.icon,
    required this.tooltip,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 40,
          height: 40,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: active ? AppColors.glassFill : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 20, color: AppColors.onGlassPrimary),
        ),
      ),
    );
  }
}
