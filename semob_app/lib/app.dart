import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'application/services/semob_sync_application_service.dart';
import 'core/design/app_colors.dart';
import 'core/design/app_nav_bar.dart';
import 'domain/entities/semob_entities.dart';
import 'features/comparison/presentation/comparison_controller.dart';
import 'features/comparison/presentation/comparison_screen.dart';
import 'features/dashboard/presentation/dashboard_controller.dart';
import 'features/dashboard/presentation/dashboard_screen.dart';
import 'features/import/infrastructure/http_file_import_service.dart';
import 'features/import/presentation/import_controller.dart';
import 'features/import/presentation/import_screen.dart';
import 'infrastructure/repos/semob_sync_repository.dart';

/// Decide o modo de execução por CAPACIDADE da plataforma, uma vez, no
/// bootstrap — não é mais uma escolha manual na UI (era o toggle "PC Local
/// / Mobile Espelho" removido).
AppExecutionMode _detectExecutionMode() {
  if (kIsWeb) return AppExecutionMode.mobileMirror;
  switch (defaultTargetPlatform) {
    case TargetPlatform.android:
    case TargetPlatform.iOS:
      return AppExecutionMode.mobileMirror;
    default:
      return AppExecutionMode.desktopLocal;
  }
}

class SemobMonitoringApp extends StatelessWidget {
  const SemobMonitoringApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Painel de Monitoramento — Transporte Coletivo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Inter',
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
        ),
      ),
      home: const _RootNavigator(),
    );
  }
}

/// Composition root (ver app-startup-and-bootstrap): monta o grafo de
/// objetos uma única vez. Nenhuma tela constrói seu próprio repositório
/// ou service.
///
/// Navegação: as 3 telas agora compartilham a mesma [AppNavBar] (sem botão
/// de voltar), então a troca entre elas é sempre uma substituição direta
/// de qual página extra fica no topo da pilha — nunca um push aninhado.
/// Isso é só uma mudança de QUEM decide a página ativa (um único
/// [_onNavigate]); a estrutura de Navigator/MaterialPage em si não mudou,
/// então fica fora do escopo da reescrita futura "do zero" combinada à
/// parte.
class _RootNavigator extends StatefulWidget {
  const _RootNavigator();

  @override
  State<_RootNavigator> createState() => _RootNavigatorState();
}

class _RootNavigatorState extends State<_RootNavigator> {
  late final _mode = _detectExecutionMode();
  late final _repository = SemobSyncRepository();
  late final _service = SemobSyncApplicationService(
    repository: _repository,
    initialMode: _mode,
  )..initialize();
  late final _dashboardController = DashboardController(service: _service);
  late final _importController = ImportController(
    service: HttpFileImportService(apiBaseUrl: _repository.apiBaseUrl),
  );
  late final _comparisonController = ComparisonController(service: _service);

  AppSection _active = AppSection.dashboard;

  void _onNavigate(AppSection section) => setState(() => _active = section);

  @override
  void dispose() {
    _dashboardController.dispose();
    _comparisonController.dispose();
    _service.dispose();
    _repository.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Navigator(
      pages: [
        MaterialPage(
          key: const ValueKey('dashboard'),
          child: DashboardScreen(controller: _dashboardController, onNavigate: _onNavigate),
        ),
        if (_active == AppSection.comparacao)
          MaterialPage(
            key: const ValueKey('comparison'),
            child: ComparisonScreen(controller: _comparisonController, onNavigate: _onNavigate),
          ),
        if (_active == AppSection.importacao)
          MaterialPage(
            key: const ValueKey('import'),
            child: ImportScreen(controller: _importController, onNavigate: _onNavigate),
          ),
      ],
      onDidRemovePage: (page) {
        setState(() => _active = AppSection.dashboard);
      },
    );
  }
}
