import 'dart:io';

import 'package:semob_etl_api/src/dominio/detector_tipo_relatorio.dart';
import 'package:semob_etl_api/src/dominio/relatorio_invalido_exception.dart';
import 'package:semob_etl_api/src/infraestrutura/leitor_html_smart_report.dart';

/// Uso: `dart run tool/classificar_arquivos.dart <pasta_com_os_html>`
void main(List<String> argumentos) {
  if (argumentos.isEmpty) {
    stderr.writeln('Uso: dart run tool/classificar_arquivos.dart <pasta>');
    exitCode = 64;
    return;
  }

  final leitor = LeitorHtmlSmartReport();
  final arquivos = Directory(argumentos.first)
      .listSync()
      .whereType<File>()
      .where((arquivo) => arquivo.path.toLowerCase().endsWith('.html'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  for (final arquivo in arquivos) {
    final nome = arquivo.uri.pathSegments.last;

    try {
      final tabelas = leitor.ler(arquivo.readAsBytesSync());
      for (final (i, tabela) in tabelas.indexed) {
        final tipo = DetectorTipoRelatorio.detectar(nome, tabela.cabecalhos);
        print('${nome.padRight(36)} tabela ${i + 1}: ${tipo.name}');
        print('   ${tabela.cabecalhos}');
      }
    } on RelatorioInvalidoException catch (erro) {
      print('${nome.padRight(36)} INVÁLIDO: ${erro.codigo.name}');
    }
  }
}