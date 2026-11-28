import 'package:shelf/shelf.dart';

import '../dominio/consulta_de_deltas.dart';
import 'erro_de_api.dart';
import 'serializadores.dart';

/// `GET /api/v1/sync/deltas`: o que mudou desde o cursor do app.
class RotasDeSincronizacao {
  RotasDeSincronizacao(this._consulta);

  static const limiteMaximoPorPagina = 1000;

  final ConsultaDeDeltas _consulta;

  Future<Response> deltas(Request request) async {
    final desde = _inteiro(request, 'since_epoch_ms', padrao: 0, minimo: 0);
    final limite = _inteiro(
      request,
      'limit',
      padrao: 500,
      minimo: 1,
      maximo: limiteMaximoPorPagina,
    );

    final pagina = await _consulta.consultarDeltas(desde, limite: limite);
    return respostaJson(paginaParaJson(pagina));
  }

  static int _inteiro(
    Request request,
    String nome, {
    required int padrao,
    required int minimo,
    int? maximo,
  }) {
    final texto = request.url.queryParameters[nome];
    if (texto == null) return padrao;
    final valor = int.tryParse(texto);
    if (valor == null || valor < minimo || (maximo != null && valor > maximo)) {
      final faixa = maximo == null ? '>= $minimo' : 'entre $minimo e $maximo';
      throw ErroDeApi(
        422,
        'INVALID_QUERY_PARAMETER',
        'O parâmetro $nome deve ser um inteiro $faixa.',
      );
    }
    return valor;
  }
}
