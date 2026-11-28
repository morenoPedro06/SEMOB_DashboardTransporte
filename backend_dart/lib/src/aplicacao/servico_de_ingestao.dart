import '../dominio/detector_tipo_relatorio.dart';
import '../dominio/documento_para_gravar.dart';
import '../dominio/leitor_de_relatorio.dart';
import '../dominio/repositorio_de_documentos.dart';
import '../dominio/tabela_bruta.dart';
import '../dominio/transformador_de_tabela.dart';
import 'resultado_ingestao.dart';

/// Caso de uso: recebe um relatório e o transforma em documentos gravados.
///
/// O arquivo é aceito ou recusado por inteiro: se qualquer tabela for
/// inválida, a exceção sobe e nada é gravado.
class ServicoDeIngestao {
  ServicoDeIngestao({
    required this._leitor,
    required this._transformador,
    required this._repositorio,
  });

  final LeitorDeRelatorio _leitor;
  final TransformadorDeTabela _transformador;
  final RepositorioDeDocumentos _repositorio;

  /// Lança [RelatorioInvalidoException] quando o arquivo não pode ser aproveitado.
  Future<ResultadoIngestao> ingerir({
    required String nomeArquivo,
    required List<int> conteudo,
  }) async {
    final resultados = <ResultadoDaTabela>[];
    final documentos = <DocumentoParaGravar>[];

    for (final tabela in _leitor.ler(conteudo)) {
      final (resultado, gerados) = _processar(nomeArquivo, tabela);
      resultados.add(resultado);
      documentos.addAll(gerados);
    }

    final gravados =
        documentos.isEmpty ? 0 : await _repositorio.gravar(documentos, arquivoOrigem: nomeArquivo);

    return ResultadoIngestao(
      nomeArquivo: nomeArquivo,
      tabelas: resultados,
      documentosGravados: gravados,
    );
  }

  (ResultadoDaTabela, List<DocumentoParaGravar>) _processar(
    String nomeArquivo,
    TabelaBruta tabela,
  ) {
    final tipo = DetectorTipoRelatorio.detectar(nomeArquivo, tabela.cabecalhos);

    if (!_transformador.suporta(tipo)) {
      return (
        ResultadoDaTabela(
          tipo: tipo,
          linhasLidas: tabela.linhas.length,
          documentosGerados: 0,
          aviso: 'Tipo ${tipo.valor} ainda não gera documentos; '
              'tabela lida e ignorada.',
        ),
        const <DocumentoParaGravar>[],
      );
    }

    final transformacao = _transformador.transformar(tipo, tabela);
    return (
      ResultadoDaTabela(
        tipo: tipo,
        linhasLidas: tabela.linhas.length,
        documentosGerados: transformacao.documentos.length,
        linhasRejeitadas: transformacao.rejeitadas,
      ),
      transformacao.documentos,
    );
  }
}
