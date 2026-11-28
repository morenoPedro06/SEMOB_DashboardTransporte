import 'package:mongo_dart/mongo_dart.dart';

import '../dominio/consulta_de_deltas.dart';
import '../dominio/documento_para_gravar.dart';
import '../dominio/pagina_de_deltas.dart';
import '../dominio/repositorio_de_documentos.dart';
import 'construtor_de_atualizacao.dart';
import 'normalizador_bson.dart';

/// Implementação do repositório sobre o MongoDB.
class RepositorioMongo implements RepositorioDeDocumentos, ConsultaDeDeltas {
  RepositorioMongo(this._banco, {DateTime Function()? relogio})
      : _relogio = relogio ?? DateTime.now;

  /// Abre a conexão. A [uri] deve incluir o nome do banco,
  /// por exemplo `mongodb://localhost:27017/semob_scs`.
  static Future<RepositorioMongo> conectar(
    String uri, {
    DateTime Function()? relogio,
  }) async {
    final banco = await Db.create(uri);
    await banco.open();
    return RepositorioMongo(banco, relogio: relogio);
  }

  final Db _banco;
  final DateTime Function() _relogio;

  static const _ordemDosDeltas = <String, Object>{
    'metadados.sync_epoch_ms': 1,
    '_id': 1,
  };

  DbCollection _colecao(Colecao colecao) => _banco.collection(colecao.nome);

  /// Cria os índices de consulta por data, por linha e do delta sync.
  Future<void> garantirIndices() async {
    final diario = _colecao(Colecao.consolidadoDiario);
    await diario.createIndex(keys: {'data': 1});
    await diario.createIndex(keys: {'metadados.sync_epoch_ms': 1});

    final linhas = _colecao(Colecao.operacaoLinhas);
    await linhas.createIndex(keys: {'linha': 1, 'data': 1});
    await linhas.createIndex(keys: {'metadados.sync_epoch_ms': 1});
  }

  /// Grava em ordem: se duas contribuições tocarem o mesmo caminho do mesmo
  /// documento, a última da lista vence.
  @override
  Future<int> gravar(
    List<DocumentoParaGravar> documentos, {
    required String arquivoOrigem,
  }) async {
    final agora = _relogio();
    var gravados = 0;

    for (final colecao in Colecao.values) {
      final daColecao = documentos.where((d) => d.colecao == colecao).toList();
      if (daColecao.isEmpty) continue;

      final resultado = await _colecao(colecao).bulkWrite([
        for (final documento in daColecao)
          <String, Object>{
            'updateOne': <String, Object>{
              'filter': <String, Object>{'_id': documento.id},
              'update': montarAtualizacao(
                documento,
                agora: agora,
                arquivoOrigem: arquivoOrigem,
              ),
              'upsert': true,
            },
          },
      ]);

      if (resultado.hasWriteErrors) {
        throw StateError(
          'Falha ao gravar em ${colecao.nome}: ${resultado.writeErrors}',
        );
      }
      gravados += resultado.nUpserted + resultado.nModified;
    }
    return gravados;
  }

  @override
  Future<PaginaDeDeltas> consultarDeltas(
    int desdeEpochMs, {
    int limite = 500,
  }) async {
    final tetos = <int>[];

    Future<List<Map<String, Object?>>> pagina(Colecao colecao) async {
      final dados = _colecao(colecao);
      final primeira = _comoMapas(
        await dados
            .modernFind(
              filter: {'metadados.sync_epoch_ms': {r'$gt': desdeEpochMs}},
              sort: _ordemDosDeltas,
              limit: limite,
            )
            .toList(),
      );
      if (primeira.length < limite) return primeira;

      // Página cheia: completa o grupo do instante da borda, para nunca
      // entregar só parte de uma mesma gravação.
      final borda = PaginaDeDeltas.epochDe(primeira.last, desdeEpochMs);
      final restante = _comoMapas(
        await dados
            .modernFind(
              filter: {
                'metadados.sync_epoch_ms': borda,
                '_id': {r'$nin': primeira.map((d) => d['_id']).toList()},
              },
              sort: _ordemDosDeltas,
            )
            .toList(),
      );
      tetos.add(borda);
      return [...primeira, ...restante];
    }

    final diario = await pagina(Colecao.consolidadoDiario);
    final linhas = await pagina(Colecao.operacaoLinhas);

    return PaginaDeDeltas.montar(
      desdeEpochMs: desdeEpochMs,
      consolidadoDiario: diario,
      operacaoLinhas: linhas,
      tetosDeCursor: tetos,
    );
  }

  static List<Map<String, Object?>> _comoMapas(
    List<Map<String, dynamic>> documentos,
  ) =>
      [for (final d in documentos) normalizarBson(d)! as Map<String, Object?>];

  Future<void> fechar() => _banco.close();
}
