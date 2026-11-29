import 'package:flutter/material.dart';

import '../../../../application/ingestion/import_controller.dart';
import '../../../../core/design/app_colors.dart';
import '../../../../domain/ingestion/ingestion_models.dart';

/// Área de importação: toque no "+" para escolher os relatórios HTML,
/// acompanhe o envio e veja o que a API processou.
class ImportacaoFocusPanel extends StatelessWidget {
  const ImportacaoFocusPanel({super.key, required this.controller});

  final ImportController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Adicione o arquivo HTML aqui',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Lexend',
                fontWeight: FontWeight.w700,
                fontSize: 30,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Center(child: _PickButton(controller: controller)),
            const SizedBox(height: 12),
            Flexible(child: _Feedback(controller: controller)),
          ],
        );
      },
    );
  }
}

class _PickButton extends StatelessWidget {
  const _PickButton({required this.controller});

  final ImportController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.isUploading) {
      return const SizedBox(
        height: 100,
        width: 100,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Semantics(
      button: true,
      label: 'Escolher relatórios HTML',
      child: InkWell(
        key: const ValueKey('import-pick'),
        borderRadius: BorderRadius.circular(24),
        onTap: controller.pickAndUpload,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 40),
          child: Text(
            '+',
            style: TextStyle(
              fontFamily: 'Lexend',
              fontWeight: FontWeight.w700,
              fontSize: 100,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback({required this.controller});

  final ImportController controller;

  @override
  Widget build(BuildContext context) {
    switch (controller.status) {
      case ImportStatus.idle:
        return const SizedBox.shrink();
      case ImportStatus.uploading:
        return const Text(
          'Enviando e processando...',
          textAlign: TextAlign.center,
        );
      case ImportStatus.failed:
        return Text(
          controller.errorMessage ?? 'Falha ao enviar os arquivos.',
          key: const ValueKey('import-error'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFFB3261E)),
        );
      case ImportStatus.done:
        return ListView(
          shrinkWrap: true,
          children: [
            for (final r in controller.results) _ResultTile(result: r),
          ],
        );
    }
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.result});

  final IngestionFileResult result;

  @override
  Widget build(BuildContext context) {
    final ok = !result.hasRejections;
    return ListTile(
      dense: true,
      leading: Icon(
        ok ? Icons.check_circle_outline : Icons.warning_amber_rounded,
        color: ok ? const Color(0xFF2E7D32) : const Color(0xFFB26A00),
      ),
      title: Text(result.fileName),
      subtitle: Text(
        '${result.documentsGenerated} documentos gerados, '
        '${result.documentsWritten} gravados'
        '${ok ? '' : ' (com rejeições)'}',
      ),
    );
  }
}
