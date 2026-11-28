import 'dart:convert';

import 'package:html/dom.dart';
import 'package:html/parser.dart' as html;

import '../dominio/leitor_de_relatorio.dart';
import '../dominio/relatorio_invalido_exception.dart';
import '../dominio/tabela_bruta.dart';

/// Lê os relatórios HTML legados do Smart Report.
///
/// Um arquivo pode conter várias tabelas `data`. A de metadados ("Gerado por
/// Smart Report") é ignorada, e cada tabela de dados vira uma [TabelaBruta],
/// na ordem em que aparece no arquivo.
class LeitorHtmlSmartReport implements LeitorDeRelatorio {
  LeitorHtmlSmartReport({this.limiteDeInconsistencias = 0.30})
      : assert(limiteDeInconsistencias >= 0 && limiteDeInconsistencias <= 1);

  /// Proporção máxima de linhas rejeitadas **por tabela**; acima dela o
  /// arquivo é recusado.
  final double limiteDeInconsistencias;

  // A tabela de metadados tem, como primeiro cabeçalho, o link do fornecedor.
  static const _marcaDeMetadados = 'SmartDataSource';

  @override
  List<TabelaBruta> ler(List<int> bytes) {
    final documento = html.parse(_decodificar(bytes));
    final tabelas = _tabelasDeDados(documento);
    return [for (final tabela in tabelas) _converter(tabela)];
  }

  // O Smart Report declara Cp1252. O latin1 cobre os acentos do português;
  // só difere no intervalo 0x80-0x9F (aspas curvas, euro).
  String _decodificar(List<int> bytes) => latin1.decode(bytes);

  List<Element> _tabelasDeDados(Document documento) {
    final tabelas = documento
        .querySelectorAll('table.data')
        .where((tabela) => !_ehTabelaDeMetadados(tabela))
        .toList();

    if (tabelas.isEmpty) {
      throw RelatorioInvalidoException(
        CodigoErroRelatorio.semTabelaDeDados,
        'Nenhuma tabela de dados (class="data") foi encontrada, '
        'além da de metadados.',
      );
    }
    return tabelas;
  }

  bool _ehTabelaDeMetadados(Element tabela) =>
      tabela.querySelector('th')?.text.contains(_marcaDeMetadados) ?? false;

  TabelaBruta _converter(Element tabela) {
    final cabecalhos = _extrairCabecalhos(tabela);
    final (linhas, inconsistencias) = _extrairLinhas(tabela, cabecalhos.length);
    _validarLimite(linhas.length, inconsistencias.length);

    return TabelaBruta(
      cabecalhos: cabecalhos,
      linhas: linhas,
      inconsistencias: inconsistencias,
    );
  }

  List<String> _extrairCabecalhos(Element tabela) {
    final cabecalhos =
        tabela.querySelectorAll('th').map((th) => th.text.trim()).toList();
    if (cabecalhos.isEmpty) {
      throw RelatorioInvalidoException(
        CodigoErroRelatorio.semCabecalhos,
        'Uma tabela de dados não tem células de cabeçalho (th).',
      );
    }
    return cabecalhos;
  }

  (List<List<String>>, List<InconsistenciaDeLinha>) _extrairLinhas(
    Element tabela,
    int celulasEsperadas,
  ) {
    final linhas = <List<String>>[];
    final inconsistencias = <InconsistenciaDeLinha>[];
    var numeroDaLinha = 0;

    for (final tr in tabela.querySelectorAll('tr')) {
      final celulas =
          tr.querySelectorAll('td').map((td) => td.text.trim()).toList();
      if (celulas.isEmpty) continue; // linha de cabeçalho ou vazia

      numeroDaLinha++;
      if (celulas.length == celulasEsperadas) {
        linhas.add(celulas);
      } else {
        inconsistencias.add(
          InconsistenciaDeLinha(
            numeroDaLinha: numeroDaLinha,
            primeiraCelula: celulas.first,
            celulasEsperadas: celulasEsperadas,
            celulasEncontradas: celulas.length,
          ),
        );
      }
    }
    return (linhas, inconsistencias);
  }

  void _validarLimite(int validas, int rejeitadas) {
    final total = validas + rejeitadas;
    if (total == 0) return;

    final proporcao = rejeitadas / total;
    if (proporcao > limiteDeInconsistencias) {
      throw RelatorioInvalidoException(
        CodigoErroRelatorio.inconsistenciasAcimaDoLimite,
        '$rejeitadas de $total linhas rejeitadas '
        '(${(proporcao * 100).toStringAsFixed(1)}%), acima do limite de '
        '${(limiteDeInconsistencias * 100).toStringAsFixed(0)}%.',
      );
    }
  }
}