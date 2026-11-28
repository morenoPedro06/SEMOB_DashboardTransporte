import 'tipo_relatorio.dart';

class DetectorTipoRelatorio {
  static TipoRelatorio detectar(String nomeArquivo, List<String> colunas) {
    final conjunto = colunas.map((coluna) => coluna.trim()).toSet();

    return _porColunas(conjunto) ??
        _porNome(nomeArquivo) ??
        TipoRelatorio.naoClassificado;
  }

  static TipoRelatorio? _porColunas(Set<String> colunas) {
    for (final regra in _regrasPorColunas) {
      if (regra.casaCom(colunas)) return regra.tipo;
    }
    return null;
  }

  static TipoRelatorio? _porNome(String nomeArquivo) {
    final nome = nomeArquivo.toUpperCase();
    for (final (trecho, tipo) in _regrasPorNome) {
      if (nome.contains(trecho)) return tipo;
    }
    return null;
  }

  // A ORDEM das listas é a prioridade: a primeira regra que casar vence.
  static const _regrasPorColunas = [
    _RegraPorColunas(
      tipo: TipoRelatorio.fcv,
      exigidas: {'manha_p', 'manha_r', 'tarde_p', 'noite_p'},
    ),
    _RegraPorColunas(
      tipo: TipoRelatorio.passageiros,
      exigidas: {'Catraca', 'Antecipados', 'Não Pagantes'},
    ),
    _RegraPorColunas(
      tipo: TipoRelatorio.resumoGeral,
      exigidas: {'kmProd', 'kmImprod', 'nrViagensProgr'},
    ),
    _RegraPorColunas(
      tipo: TipoRelatorio.partidasFaixaHr,
      exigidas: {'Linha', 'Fx_Hor', 'Partidas'},
    ),
    _RegraPorColunas(
      tipo: TipoRelatorio.resumoLinhas,
      exigidas: {'Linha', 'kmTotal', 'nrViagens'},
    ),
    _RegraPorColunas(
      tipo: TipoRelatorio.resumoFaixaHr,
      exigidas: {'Fx_Hor', 'Nr_Veiculos', 'Nr_Viagens'},
      proibidas: {'Linha'},
    ),
        _RegraPorColunas(
      tipo: TipoRelatorio.viagensRealizadas,
      exigidas: {'Prefixo', 'inicioRealizado', 'fimRealizado', 'kmImprod'},
      proibidas: {'inicioProgramado'},
    ),
    _RegraPorColunas(
      tipo: TipoRelatorio.viagensIrregulares,
      exigidas: {'Atendimento', 'statusSaida', 'statusChegada', 'inicioProgramado'},
    ),
    _RegraPorColunas(
      tipo: TipoRelatorio.saldoCartoes,
      exigidas: {'Série', 'Saldo Final'},
    ),
    _RegraPorColunas(
      tipo: TipoRelatorio.vendasEUtilizacao,
      exigidas: {'Total Vendas', 'Total Utilização', 'Crédito Circulante'},
    ),
  ];

  // O resumo por faixa vem ANTES de partidas: "_RESUMO_FXHR_" contém "_FXHR_".
  static const _regrasPorNome = <(String, TipoRelatorio)>[
    ('_FCV_', TipoRelatorio.fcv),
    ('PASSAGEIROS', TipoRelatorio.passageiros),
    ('_RESUMO_FXHR_', TipoRelatorio.resumoFaixaHr),
    ('_LINHAS_', TipoRelatorio.resumoLinhas),
    ('_FXHR_', TipoRelatorio.partidasFaixaHr),
  ];
}

class _RegraPorColunas {
  const _RegraPorColunas({
    required this.tipo,
    required this.exigidas,
    this.proibidas = const {},
  });

  final TipoRelatorio tipo;
  final Set<String> exigidas;
  final Set<String> proibidas;

  bool casaCom(Set<String> colunas) =>
      colunas.containsAll(exigidas) && colunas.intersection(proibidas).isEmpty;
}