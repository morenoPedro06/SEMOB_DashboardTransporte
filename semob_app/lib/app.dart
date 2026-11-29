import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'application/auth/auth_controller.dart';
import 'application/ingestion/import_controller.dart';
import 'application/services/semob_sync_application_service.dart';
import 'core/config/app_config.dart';
import 'core/design/app_toast.dart';
import 'core/design/presentation_mode.dart';
import 'core/design/app_colors.dart';
import 'core/design/app_nav_bar.dart';
import 'domain/entities/semob_entities.dart';
import 'features/login/presentation/login_screen.dart';
import 'features/dashboard/presentation/comparacao_controller.dart';
import 'features/dashboard/presentation/comparacao_screen.dart';
import 'features/dashboard/presentation/dashboard_controller.dart';
import 'features/dashboard/presentation/dashboard_screen.dart';
import 'features/dashboard/presentation/importacao_screen.dart';

import 'infrastructure/auth/http_auth_gateway.dart';
import 'infrastructure/auth/prefs_session_store.dart';
import 'infrastructure/ingestion/http_ingestion_gateway.dart';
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
      scaffoldMessengerKey: AppToast.messengerKey,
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

/// Composition root: monta o grafo de objetos uma única vez.
///
/// O login decide o que aparece: restaurando sessão (spinner), tela de
/// login ou o app autenticado. Dentro do app, [_active] escolhe a tela;
/// "comparação" ainda não existe e cai no painel.
class _RootNavigator extends StatefulWidget {
  const _RootNavigator();

  @override
  State<_RootNavigator> createState() => _RootNavigatorState();
}

class _RootNavigatorState extends State<_RootNavigator> {
  late final _mode = _detectExecutionMode();
  late final _repository = SemobSyncRepository(
    apiBaseUrl: AppConfig.apiBaseUrl,
  );
  late final _service = SemobSyncApplicationService(
    repository: _repository,
    initialMode: _mode,
  );
  late final _dashboardController = DashboardController(service: _service);
  late final _comparacaoController = ComparacaoController(service: _service);
  final _presentation = PresentationController();
  late final _auth = AuthController(
    gateway: HttpAuthGateway(baseUrl: AppConfig.apiBaseUrl),
    store: PrefsSessionStore(),
  );
  late final _importController = ImportController(
    gateway: HttpIngestionGateway(baseUrl: AppConfig.apiBaseUrl),
    pickFiles: pickReportsFromSystem,
    sessionToken: () => _auth.sessionToken,
    onUploaded: _service.synchronizeDeltas,
    onSessionRejected: _auth.handleSessionRejected,
    notify: (message, {required isError}) => AppToast.show(
      message,
      kind: isError ? ToastKind.error : ToastKind.success,
    ),
  );

  AppSection _active = AppSection.dashboard;
  bool _started = false;
  AuthStage _lastStage = AuthStage.restoring;

  @override
  void initState() {
    super.initState();
    _auth.addListener(_startDataOnceAuthenticated);
    _auth.addListener(_toastOnAuthChange);
    _auth.restoreSession();
  }

  /// Avisa transições do login (código enviado, entrou, saiu).
  void _toastOnAuthChange() {
    final stage = _auth.stage;
    if (stage == _lastStage) return;
    final previous = _lastStage;
    _lastStage = stage;
    switch (stage) {
      case AuthStage.askCode:
        AppToast.show(
          'Código enviado para ${_auth.email}. Confira sua caixa de entrada.',
          kind: ToastKind.success,
        );
      case AuthStage.authenticated:
        if (previous == AuthStage.askCode) {
          AppToast.show('Login realizado com sucesso.', kind: ToastKind.success);
        }
      case AuthStage.askEmail:
        if (previous == AuthStage.authenticated) {
          final expired = _auth.errorMessage;
          AppToast.show(
            expired ?? 'Você saiu da sua conta.',
            kind: expired == null ? ToastKind.info : ToastKind.error,
          );
        }
      case AuthStage.restoring:
        break;
    }
  }

  /// Só busca dados depois de autenticado (e uma única vez).
  void _startDataOnceAuthenticated() {
    if (_started || _auth.stage != AuthStage.authenticated) return;
    _started = true;
    _service.initialize();
  }

  void _onNavigate(AppSection section) => setState(() => _active = section);

  @override
  void dispose() {
    _auth.dispose();
    _presentation.dispose();
    _comparacaoController.dispose();
    _importController.dispose();
    _dashboardController.dispose();
    _service.dispose();
    _repository.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _auth,
      builder: (context, _) {
        switch (_auth.stage) {
          case AuthStage.restoring:
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          case AuthStage.askEmail:
          case AuthStage.askCode:
            return LoginScreen(controller: _auth);
          case AuthStage.authenticated:
            return _buildAuthenticated();
        }
      },
    );
  }

  Widget _buildAuthenticated() {
    switch (_active) {
      case AppSection.importacao:
        return ImportacaoScreen(
          controller: _dashboardController,
          importController: _importController,
          onNavigate: _onNavigate,
          onLogout: _auth.logout,
          presentation: _presentation,
        );
      case AppSection.comparacao:
        return ComparacaoScreen(
          controller: _dashboardController,
          comparacao: _comparacaoController,
          onNavigate: _onNavigate,
          onLogout: _auth.logout,
          presentation: _presentation,
        );
      case AppSection.dashboard:
        return DashboardScreen(
          controller: _dashboardController,
          onNavigate: _onNavigate,
          onLogout: _auth.logout,
          presentation: _presentation,
        );
    }
  }
}
