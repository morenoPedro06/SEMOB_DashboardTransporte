import '../aplicacao/resultado_ingestao.dart';
import '../dominio/pagina_de_deltas.dart';

/// Contrato que o app Flutter lê em `GET /api/v1/sync/deltas`.
Map<String, Object?> paginaParaJson(PaginaDeDeltas pagina) => {
      'since_epoch_ms': pagina.desdeEpochMs,
      'latest_epoch_ms': pagina.ultimoEpochMs,
      'has_updates': pagina.temAtualizacoes,
      'has_more': pagina.temMais,
      'consolidado_diario_deltas': pagina.consolidadoDiario,
      'operacao_linhas_deltas': pagina.operacaoLinhas,
    };

/// Resumo de uma ingestão, para o usuário ver o que foi aproveitado.
Map<String, Object?> resultadoParaJson(ResultadoIngestao resultado) => {
      'nome_arquivo': resultado.nomeArquivo,
      'documentos_gerados': resultado.documentosGerados,
      'documentos_gravados': resultado.documentosGravados,
      'tem_rejeicoes': resultado.temRejeicoes,
      'tabelas': [
        for (final tabela in resultado.tabelas)
          {
            'tipo': tabela.tipo.valor,
            'linhas_lidas': tabela.linhasLidas,
            'documentos_gerados': tabela.documentosGerados,
            'aviso': tabela.aviso,
            'linhas_rejeitadas': [
              for (final linha in tabela.linhasRejeitadas)
                {
                  'primeira_celula': linha.primeiraCelula,
                  'motivo': linha.motivo,
                },
            ],
          },
      ],
    };
