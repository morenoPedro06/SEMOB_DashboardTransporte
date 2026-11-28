@Tags(['integracao'])
library;

import 'dart:io';

import 'package:mongo_dart/mongo_dart.dart';
import 'package:semob_etl_api/src/dominio/documento_para_gravar.dart';
import 'package:semob_etl_api/src/infraestrutura/repositorio_mongo.dart';
import 'package:test/test.dart';

/// Precisa de um MongoDB real. Defina MONGO_URI sem nome de banco, por exemplo
/// `mongodb://localhost:27018`. Sem a variável, os testes são ignorados.
final _uriBase = Platform.environment['MONGO_URI'];

DocumentoParaGravar _documento(
  String id,
  Map<String, Object?> campos, {
  Colecao colecao = Colecao.consolidadoDiario,
}) =>
    DocumentoParaGravar(colecao: colecao, id: id, campos: campos);

void main() {
  late String uri;
  late RepositorioMongo repositorio;
  var agora = DateTime.utc(2026, 11, 27, 12);

  setUp(() async {
    // Um banco novo por teste: nenhum teste enxerga o que o outro gravou.
    uri = '$_uriBase/semob_teste_${DateTime.now().microsecondsSinceEpoch}';
    agora = DateTime.utc(2026, 11, 27, 12);
    repositorio = await RepositorioMongo.conectar(uri, relogio: () => agora);
    await repositorio.garantirIndices();
  });

  tearDown(() async {
    await repositorio.fechar();
    final limpeza = await Db.create(uri);
    await limpeza.open();
    await limpeza.drop();
    await limpeza.close();
  });

  group(
    'RepositorioMongo',
    skip: _uriBase == null ? 'defina MONGO_URI para rodar com MongoDB real' : false,
    () {
      test('contribuições do mesmo dia se mesclam em um único documento',
          () async {
        final gravados = await repositorio.gravar([
          _documento('2026-08-01', {
            'data': '2026-08-01',
            'viagens': {'programadas': 900},
          }),
          _documento('2026-08-01', {
            'data': '2026-08-01',
            'passageiros': {'total': 1250},
          }),
        ], arquivoOrigem: 'mensal.html');

        final pagina = await repositorio.consultarDeltas(0);
        final documento = pagina.consolidadoDiario.single;
        expect(gravados, 2);
        expect(documento['_id'], '2026-08-01');
        expect((documento['viagens'] as Map)['programadas'], 900);
        expect((documento['passageiros'] as Map)['total'], 1250);
        final metadados = documento['metadados'] as Map;
        expect(metadados['versao'], 2);
        expect(metadados['sync_epoch_ms'], agora.millisecondsSinceEpoch);
        expect(metadados['ultimo_arquivo_origem'], 'mensal.html');
      });

      test('regravar o mesmo arquivo mantém os dados e sobe a versão', () async {
        final documento = _documento('2026-08-01', {
          'data': '2026-08-01',
          'viagens': {'programadas': 900},
        });

        await repositorio.gravar([documento], arquivoOrigem: 'a.html');
        agora = agora.add(const Duration(minutes: 5));
        await repositorio.gravar([documento], arquivoOrigem: 'a.html');

        final pagina = await repositorio.consultarDeltas(0);
        final salvo = pagina.consolidadoDiario.single;
        expect((salvo['viagens'] as Map)['programadas'], 900);
        expect((salvo['metadados'] as Map)['versao'], 2);
      });

      test('um relatório não apaga o que outro gravou no mesmo documento',
          () async {
        await repositorio.gravar([
          _documento('2026-08-01', {
            'data': '2026-08-01',
            'passageiros': {'total': 1250},
          }),
        ], arquivoOrigem: 'passageiros.html');
        agora = agora.add(const Duration(minutes: 5));
        await repositorio.gravar([
          _documento('2026-08-01', {
            'data': '2026-08-01',
            'viagens': {'programadas': 900},
          }),
        ], arquivoOrigem: 'fcv.html');

        final salvo = (await repositorio.consultarDeltas(0)).consolidadoDiario.single;
        expect((salvo['passageiros'] as Map)['total'], 1250);
        expect((salvo['viagens'] as Map)['programadas'], 900);
      });

      test('deltas devolvem só o que mudou depois do cursor', () async {
        await repositorio.gravar([
          _documento('2026-08-01', {'data': '2026-08-01'}),
        ], arquivoOrigem: 'a.html');
        final primeiro = agora.millisecondsSinceEpoch;
        agora = agora.add(const Duration(minutes: 5));
        await repositorio.gravar([
          _documento('2026-08-02', {'data': '2026-08-02'}),
          _documento('2026-08-02_L01', {
            'data': '2026-08-02',
            'linha': '01',
          }, colecao: Colecao.operacaoLinhas),
        ], arquivoOrigem: 'b.html');

        final pagina = await repositorio.consultarDeltas(primeiro);

        expect(pagina.consolidadoDiario.map((d) => d['_id']), ['2026-08-02']);
        expect(pagina.operacaoLinhas.map((d) => d['_id']), ['2026-08-02_L01']);
        expect(pagina.ultimoEpochMs, agora.millisecondsSinceEpoch);
        expect(pagina.temMais, isFalse);
      });

      test('página cheia entrega o grupo inteiro da mesma gravação', () async {
        await repositorio.gravar([
          for (var dia = 1; dia <= 5; dia++)
            _documento('2026-08-0$dia', {'data': '2026-08-0$dia'}),
        ], arquivoOrigem: 'a.html');

        final pagina = await repositorio.consultarDeltas(0, limite: 2);

        expect(pagina.consolidadoDiario, hasLength(5));
        expect(pagina.ultimoEpochMs, agora.millisecondsSinceEpoch);
        final seguinte = await repositorio.consultarDeltas(pagina.ultimoEpochMs);
        expect(seguinte.temAtualizacoes, isFalse);
      });
    },
  );
}
