
import 'package:flutter/material.dart';

enum AppSection { dashboard, comparacao, importacao }

class AppNavBar extends StatelessWidget implements PreferredSizeWidget {
  const AppNavBar({
    super.key,
    required this.active,
    this.compact = false,
    this.onNavigate,
    this.trailing,
    this.onLogout,
    this.onPresent,
  });

  final AppSection active;
  final bool compact;
  final ValueChanged<AppSection>? onNavigate;
  final Widget? trailing;
  final VoidCallback? onLogout;
  final VoidCallback? onPresent;

  static const Color navy = Color(0xFF26366F);

  @override
  Size get preferredSize =>
      Size.fromHeight(compact ? 58 : 76);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: preferredSize.height,
      color: navy,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 28,
      ),
      child: Row(
        children: [
          Image.asset(
            'assets/branding/brasao_scs.png',
            height: compact ? 32 : 43,
            semanticLabel: 'Brasão de São Caetano do Sul',
          ),

          if (!compact) ...[
            const SizedBox(width: 12),
            const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SÃO CAETANO DO SUL',
                  style: TextStyle(
                    fontFamily: 'Lexend',
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'PREFEITURA MUNICIPAL',
                  style: TextStyle(
                    fontSize: 10,
                    color: Color(0xFFD5DAEA),
                  ),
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

          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
          if (onPresent != null)
            IconButton(
              tooltip: 'Modo apresentação',
              icon: const Icon(Icons.fullscreen, color: Colors.white),
              onPressed: onPresent,
            ),
          if (onLogout != null)
            IconButton(
              tooltip: 'Sair',
              icon: const Icon(Icons.logout, color: Colors.white),
              onPressed: onLogout,
            ),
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
        borderRadius: BorderRadius.circular(6),
        child: Container(
          width: 42,
          height: 42,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            color: active
                ? const Color(0xFF465994)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(
            icon,
            size: 21,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
