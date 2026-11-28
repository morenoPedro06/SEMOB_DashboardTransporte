import 'documento_para_gravar.dart';

/// Porta de saída do ETL: onde os documentos gerados são guardados.
///
/// A implementação real fica na infraestrutura; o domínio e a aplicação só
/// conhecem este contrato.
abstract interface class RepositorioDeDocumentos {
  /// Grava os documentos de forma idempotente: repetir a mesma chamada com os
  /// mesmos dados deixa o banco igual. [arquivoOrigem] registra de qual
  /// arquivo veio a gravação. Devolve quantos documentos foram gravados.
  Future<int> gravar(
    List<DocumentoParaGravar> documentos, {
    required String arquivoOrigem,
  });
}
