import 'dart:convert';
import 'dart:io' show File, Platform;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/design/app_background.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/design/app_nav_bar.dart';
import '../../../core/design/app_toast.dart';
import '../../../core/design/glass_card.dart';
import '../../../core/design/presentation_mode.dart';
import '../../../core/design/window_size_class.dart';
import 'comparacao_controller.dart';
import 'dashboard_controller.dart';
import 'widgets/comparacao_config_panel.dart';
import 'widgets/comparacao_grafico_panel.dart';

/// Comparativo entre dois meses. View "burra": escuta os controllers e
/// desenha; a escolha de meses/indicador e as séries vivem no
/// [ComparacaoController].
class ComparacaoScreen extends StatelessWidget {
  const ComparacaoScreen({
    super.key,
    required this.controller,
    required this.comparacao,
    required this.onNavigate,
    required this.presentation,
    this.onLogout,
  });

  final DashboardController controller;
  final ComparacaoController comparacao;
  final ValueChanged<AppSection> onNavigate;
  final PresentationController presentation;
  final VoidCallback? onLogout;

  Future<void> _download() async {
    final bytes = Uint8List.fromList(utf8.encode('﻿${comparacao.toCsv()}'));
    try {
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Salvar comparativo',
        fileName: comparacao.csvFileName,
        bytes: bytes,
        type: FileType.custom,
        allowedExtensions: const ['csv'],
      );
      final desktop = !kIsWeb &&
          (Platform.isWindows || Platform.isLinux || Platform.isMacOS);
      if (desktop && path != null) {
        await File(path).writeAsBytes(bytes);
      }
      if (kIsWeb || path != null) {
        AppToast.show('Comparativo salvo em CSV.', kind: ToastKind.success);
      }
    } on Object {
      AppToast.show('Não foi possível salvar o arquivo.', kind: ToastKind.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([controller, comparacao, presentation]),
      builder: (context, _) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final compact = windowSizeClassFor(constraints.maxWidth).isCompact;
            return AppBackground(
              child: Scaffold(
                backgroundColor: Colors.white,
                extendBodyBehindAppBar: true,
                appBar: presentation.active
                    ? null
                    : AppNavBar(
                        active: AppSection.comparacao,
                        compact: compact,
                        onNavigate: onNavigate,
                        onLogout: onLogout,
                        onPresent: presentation.toggle,
                        trailing: IconButton(
                          tooltip: controller.isSyncing
                              ? 'Sincronizando...'
                              : 'Sincronizar agora',
                          icon: controller.isSyncing
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.sync, color: Colors.white),
                          onPressed: controller.isSyncing
                              ? null
                              : controller.syncWithFeedback,
                        ),
                      ),
                body: PresentationShell(
                  controller: presentation,
                  child: SafeArea(
                    child: _Body(
                      compact: compact,
                      controller: controller,
                      comparacao: comparacao,
                      onDownload: _download,
                      onGoToImport: () => onNavigate(AppSection.importacao),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Altura mínima da janela para o layout desktop sem rolagem; abaixo disso a
/// página rola, para o gráfico não ficar espremido.
const _minHeightNoScroll = 760.0;

class _Body extends StatelessWidget {
  const _Body({
    required this.compact,
    required this.controller,
    required this.comparacao,
    required this.onDownload,
    required this.onGoToImport,
  });

  final bool compact;
  final DashboardController controller;
  final ComparacaoController comparacao;
  final VoidCallback onDownload;
  final VoidCallback onGoToImport;

  @override
  Widget build(BuildContext context) {
    final scroll =
        compact || MediaQuery.sizeOf(context).height < _minHeightNoScroll;
    final header = <Widget>[
      Text(
        'Comparativo entre meses',
        style: TextStyle(
          fontFamily: 'Lexend',
          fontWeight: FontWeight.w700,
          fontSize: compact ? 20 : 28,
          color: AppColors.onGlassPrimary,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        'Secretaria de Mobilidade Urbana · ${controller.syncStatusMessage}',
        style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
      ),
      SizedBox(height: compact ? 16 : 20),
    ];

    if (!comparacao.hasEnoughData) {
      return Padding(
        padding: EdgeInsets.all(compact ? 16 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ...header,
            Expanded(child: _EmptyState(onGoToImport: onGoToImport)),
          ],
        ),
      );
    }

    final config = GlassCard(
      padding: const EdgeInsets.all(20),
      child: ComparacaoConfigPanel(
        controller: comparacao,
        onDownload: onDownload,
      ),
    );
    final chart = GlassCard(
      padding: EdgeInsets.all(compact ? 16 : 24),
      child: ComparacaoGraficoPanel(controller: comparacao, compact: compact),
    );
    final padding = EdgeInsets.all(compact ? 16 : 24);

    if (scroll) {
      return SingleChildScrollView(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ...header,
            config,
            const SizedBox(height: 12),
            // Celular: o painel cresce com o conteúdo (gráfico com altura própria).
            if (compact) chart else SizedBox(height: 440, child: chart),
          ],
        ),
      );
    }

    // Desktop/TV: tudo cabe na tela; o gráfico ocupa o que sobra.
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...header,
          config,
          const SizedBox(height: 16),
          Expanded(child: chart),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onGoToImport});

  final VoidCallback onGoToImport;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(32),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.bar_chart_rounded, size: 56, color: AppColors.textMuted),
            const SizedBox(height: 16),
            const Text(
              'Ainda não há dois meses para comparar',
              style: TextStyle(
                fontFamily: 'Lexend',
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Importe relatórios de pelo menos dois meses diferentes.',
              style: TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onGoToImport,
              icon: const Icon(Icons.upload_file_outlined),
              label: const Text('Ir para importação'),
            ),
          ],
        ),
      ),
    );
  }
}
