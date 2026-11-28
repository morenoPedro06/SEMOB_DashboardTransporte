import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../aplicacao/servico_de_autenticacao.dart';
import '../aplicacao/servico_de_ingestao.dart';
import '../dominio/consulta_de_deltas.dart';
import 'configuracao.dart';
import 'cors.dart';
import 'erro_de_api.dart';
import 'exigir_sessao.dart';
import 'rotas_de_autenticacao.dart';
import 'rotas_de_ingestao.dart';
import 'rotas_de_sincronizacao.dart';

/// Monta a API completa: rotas, tratamento de erros e CORS.
///
/// Sem [autenticacao], as rotas de login e a ingestão respondem 503.
///
/// O CORS fica por fora do tratamento de erros, para que até as respostas de
/// erro cheguem ao navegador.
Handler montarApi({
  required ConsultaDeDeltas consulta,
  required ServicoDeIngestao servico,
  required Configuracao configuracao,
  ServicoDeAutenticacao? autenticacao,
  required void Function(Object erro, StackTrace pilha) registrarErro,
}) {
  final auth = RotasDeAutenticacao(autenticacao);
  final ingestao = RotasDeIngestao(
    servico,
    limiteDeBytes: configuracao.limiteDeBytes,
    limiteDeArquivos: configuracao.limiteDeArquivos,
  );
  final roteador = Router()
    ..get('/api/v1/sync/deltas', RotasDeSincronizacao(consulta).deltas)
    ..post('/api/v1/auth/request-token', auth.pedirCodigo)
    ..post('/api/v1/auth/verify-token', auth.verificarCodigo)
    ..post('/api/v1/auth/verify-session', auth.verificarSessao)
    ..post(
      '/api/v1/admin/ingest',
      const Pipeline()
          .addMiddleware(exigirSessao(autenticacao))
          .addHandler(ingestao.ingerir),
    );

  return const Pipeline()
      .addMiddleware(
        middlewareDeCors(origensPermitidas: configuracao.origensPermitidas),
      )
      .addMiddleware(tratarErros(registrar: registrarErro))
      .addHandler(roteador.call);
}
