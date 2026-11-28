import 'dart:io';

import 'package:semob_etl_api/src/infraestrutura/leitor_html_smart_report.dart';

/// Uso: `dart run tool/medir_leitor.dart <arquivo.html>`
void main(List<String> argumentos) {
  if (argumentos.isEmpty) {
    stderr.writeln('Uso: dart run tool/medir_leitor.dart <arquivo.html>');
    exitCode = 64;
    return;
  }

  final bytes = File(argumentos.first).readAsBytesSync();

  final cronometro = Stopwatch()..start();
  final tabelas = LeitorHtmlSmartReport().ler(bytes);
  cronometro.stop();

  final linhas = tabelas.fold(0, (soma, tabela) => soma + tabela.linhas.length);
  final memoriaEmMb = ProcessInfo.maxRss / (1024 * 1024);

  print('tabelas: ${tabelas.length}, linhas: $linhas');
  print('tempo: ${cronometro.elapsedMilliseconds} ms');
  print('pico de memória: ${memoriaEmMb.toStringAsFixed(0)} MB');
}