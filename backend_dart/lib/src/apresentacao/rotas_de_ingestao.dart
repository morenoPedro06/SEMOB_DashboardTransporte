import 'package:mime/mime.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_multipart/shelf_multipart.dart';

import '../aplicacao/resultado_ingestao.dart';
import '../aplicacao/servico_de_ingestao.dart';
import '../dominio/relatorio_invalido_exception.dart';
import 'erro_de_api.dart';
import 'mensagens_de_erro.dart';
import 'serializadores.dart';

/// `POST /api/v1/admin/ingest`: recebe relatórios no campo `files`.
///
/// O login é exigido pelo middleware `exigirSessao`. Os arquivos de um mesmo envio são
/// processados em ordem; se um for recusado, os anteriores já foram gravados.
class RotasDeIngestao {
  RotasDeIngestao(
    this._servico, {
    required this.limiteDeBytes,
    required this.limiteDeArquivos,
  });

  final ServicoDeIngestao _servico;
  final int limiteDeBytes;
  final int limiteDeArquivos;

  Future<Response> ingerir(Request request) async {
    _validarTamanho(request);
    final arquivos = await _lerArquivos(request);
    if (arquivos.isEmpty) {
      throw const ErroDeApi(
        422,
        'INGEST_NO_FILES',
        "Envie ao menos um arquivo no campo 'files'.",
      );
    }

    final resultados = <ResultadoIngestao>[];
    for (final arquivo in arquivos) {
      resultados.add(await _ingerir(arquivo.nome, arquivo.bytes));
    }
    return respostaJson([for (final r in resultados) resultadoParaJson(r)]);
  }

  /// Recusa pelo cabeçalho, antes de ler um único byte do corpo.
  void _validarTamanho(Request request) {
    final declarado = request.headers['content-length'];
    if (declarado == null) {
      throw const ErroDeApi(
        411,
        'INGEST_LENGTH_REQUIRED',
        'Envio sem Content-Length não é aceito.',
      );
    }
    final bytes = int.tryParse(declarado);
    if (bytes == null || bytes > limiteDeBytes) {
      throw ErroDeApi(
        413,
        'INGEST_TOO_LARGE',
        'Envio maior que o limite de ${limiteDeBytes ~/ (1024 * 1024)} MB.',
      );
    }
  }

  Future<List<({String nome, List<int> bytes})>> _lerArquivos(
    Request request,
  ) async {
    final formulario = request.formData();
    if (formulario == null) {
      throw const ErroDeApi(
        400,
        'INGEST_INVALID_FILE',
        'Envie os arquivos como multipart/form-data.',
      );
    }

    final arquivos = <({String nome, List<int> bytes})>[];
    try {
      await for (final campo in formulario.formData) {
        final nome = campo.filename;
        if (campo.name != 'files' || nome == null) {
          await campo.part.drain<void>();
          continue;
        }
        if (arquivos.length >= limiteDeArquivos) {
          throw ErroDeApi(
            400,
            'INGEST_INVALID_FILE',
            'No máximo $limiteDeArquivos arquivos por envio.',
          );
        }
        arquivos.add((nome: nome, bytes: await campo.part.readBytes()));
      }
    } on MimeMultipartException {
      throw const ErroDeApi(
        400,
        'INGEST_INVALID_FILE',
        'Formulário de envio inválido.',
      );
    }
    return arquivos;
  }

  Future<ResultadoIngestao> _ingerir(String nome, List<int> bytes) async {
    try {
      return await _servico.ingerir(nomeArquivo: nome, conteudo: bytes);
    } on RelatorioInvalidoException catch (erro) {
      throw ErroDeApi(
        400,
        'INGEST_INVALID_FILE',
        "Arquivo '$nome': ${mensagemDoCodigo(erro.codigo)}",
      );
    }
  }
}
