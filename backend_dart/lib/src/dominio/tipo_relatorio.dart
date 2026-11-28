enum TipoRelatorio {
  fcv('FCV'),
  resumoGeral('RESUMO_GERAL'),
  passageiros('PASSAGEIROS'),
  resumoFaixaHr('RESUMO_FX_HR'),
  resumoLinhas('RESUMO_LINHAS'),
  partidasFaixaHr('PARTIDAS_FX'),
  viagensRealizadas('VIAGENS_REALIZADAS'),
  viagensIrregulares('VIAGENS_IRREGULARES'),
  saldoCartoes('SALDO_CARTOES'),
  vendasEUtilizacao('VENDAS_UTILIZACAO'),
  naoClassificado('NAO_CLASS');

  const TipoRelatorio(this.valor);

  final String valor;
}