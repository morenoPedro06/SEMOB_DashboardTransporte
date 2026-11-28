import 'documento_para_gravar.dart';
import 'linha_rejeitada.dart';
import 'relatorio_invalido_exception.dart';
import 'sanitizador.dart';
import 'tabela_bruta.dart';
import 'tipo_relatorio.dart';

/// Documentos gerados por uma tabela e as linhas que não puderam ser usadas.
class ResultadoDaTransformacao {
  ResultadoDaTransformacao({
    required List<DocumentoParaGravar> documentos,
    required List<LinhaRejeitada> rejeitadas,
  })  : documentos = List.unmodifiable(documentos),
        rejeitadas = List.unmodifiable(rejeitadas);

  final List<DocumentoParaGravar> documentos;
  final List<LinhaRejeitada> rejeitadas;
}

/// Converte uma [TabelaBruta] nos documentos que o dashboard consome.
class TransformadorDeTabela {
  const TransformadorDeTabela({this.limiteDeRejeicao = 0.30});

  /// Proporção máxima de linhas com valor inválido; acima dela a tabela é recusada.
  final double limiteDeRejeicao;

  static const _colunasExigidas = <TipoRelatorio, Set<String>>{
    TipoRelatorio.resumoGeral: {
      'Data', 'diaSem', 'nrVeiculos', 'nrMaxVeicFx', 'nrViagensProgr',
      'nrViagensRealiz', 'Dif Viagens', 'kmProd', 'kmImprod', 'kmTotal',
    },
    TipoRelatorio.fcv: {
      'Data', 'manha_p', 'manha_r', 'tarde_p', 'tarde_r', 'noite_p',
      'noite_r', 'programadas', 'realizadas',
    },
    TipoRelatorio.passageiros: {
      'Mês', 'Dia', 'Catraca', 'Antecipados', 'Não Pagantes',
      'Total Passageiros',
    },
    TipoRelatorio.resumoFaixaHr: {'Data', 'Fx_Hor', 'Nr_Veiculos', 'Nr_Viagens'},
    TipoRelatorio.resumoLinhas: {'Data', 'Linha', 'kmTotal', 'nrViagens'},
    TipoRelatorio.partidasFaixaHr: {
      'Data', 'Linha', 'Fx_Hor', 'Nr_Veiculos', 'Nr_Viagens', 'Partidas',
    },
  };

  /// Se o tipo tem transformação definida.
  bool suporta(TipoRelatorio tipo) => _colunasExigidas.containsKey(tipo);

  ResultadoDaTransformacao transformar(TipoRelatorio tipo, TabelaBruta tabela) {
    final exigidas = _colunasExigidas[tipo];
    if (exigidas == null) {
      throw ArgumentError.value(tipo, 'tipo', 'Tipo sem transformação definida');
    }
    _validarColunas(tipo, exigidas, tabela.cabecalhos);

    final converter = _conversorDe(tipo);
    final montagens = <String, _Montagem>{};
    final rejeitadas = [
      for (final i in tabela.inconsistencias) LinhaRejeitada.deInconsistencia(i),
    ];
    var linhasDeDados = 0;
    var comValorInvalido = 0;

    for (final celulas in tabela.linhas) {
      try {
        final contribuicao = converter(_Linha(tabela.cabecalhos, celulas));
        if (contribuicao == null) continue; // rodapé: não é uma linha de dados
        linhasDeDados++;
        _juntar(montagens, contribuicao);
      } on _ErroDeCelula catch (erro) {
        linhasDeDados++;
        comValorInvalido++;
        rejeitadas.add(
          LinhaRejeitada(primeiraCelula: celulas.first, motivo: erro.descricao),
        );
      }
    }
    _validarLimite(comValorInvalido, linhasDeDados);

    return ResultadoDaTransformacao(
      documentos: [for (final m in montagens.values) m.paraDocumento()],
      rejeitadas: rejeitadas,
    );
  }

  static void _validarColunas(
    TipoRelatorio tipo,
    Set<String> exigidas,
    List<String> cabecalhos,
  ) {
    final ausentes = exigidas.difference(cabecalhos.toSet());
    if (ausentes.isNotEmpty) {
      throw RelatorioInvalidoException(
        CodigoErroRelatorio.colunasAusentes,
        'Colunas ausentes para ${tipo.valor}: ${ausentes.join(', ')}.',
      );
    }
  }

  void _validarLimite(int invalidas, int total) {
    if (total == 0) return;
    final proporcao = invalidas / total;
    if (proporcao > limiteDeRejeicao) {
      throw RelatorioInvalidoException(
        CodigoErroRelatorio.inconsistenciasAcimaDoLimite,
        '$invalidas de $total linhas com valores inválidos '
        '(${(proporcao * 100).toStringAsFixed(1)}%), acima do limite de '
        '${(limiteDeRejeicao * 100).toStringAsFixed(0)}%.',
      );
    }
  }

  static _Contribuicao? Function(_Linha) _conversorDe(TipoRelatorio tipo) =>
      switch (tipo) {
        TipoRelatorio.resumoGeral => _resumoGeral,
        TipoRelatorio.fcv => _fcv,
        TipoRelatorio.passageiros => _passageiros,
        TipoRelatorio.resumoFaixaHr => _resumoFaixaHr,
        TipoRelatorio.resumoLinhas => _resumoLinhas,
        TipoRelatorio.partidasFaixaHr => _partidasFaixaHr,
        _ => throw ArgumentError.value(tipo, 'tipo', 'Sem conversor'),
      };

  static void _juntar(Map<String, _Montagem> montagens, _Contribuicao c) {
    final chave = '${c.colecao.nome}/${c.id}';
    final lista = c.campoLista;
    if (lista == null) {
      montagens[chave] = _Montagem(c.colecao, c.id, c.campos);
      return;
    }
    montagens
        .putIfAbsent(chave, () => _Montagem(c.colecao, c.id, c.campos))
        .listas
        .putIfAbsent(lista, () => <Object?>[])
        .add(c.item);
  }
}

// ---------- conversores: uma linha da tabela vira uma contribuição ----------
// Devolvem null para rodapés (data ausente ou "Total ...").

_Contribuicao? _resumoGeral(_Linha l) {
  final data = l.dataIso('Data');
  if (data == null) return null;
  return _Contribuicao(Colecao.consolidadoDiario, data, {
    'data': data,
    'dia_semana': l.texto('diaSem'),
    'frota': {
      'veiculos_total': l.inteiro('nrVeiculos'),
      'max_veiculos_faixa': l.inteiro('nrMaxVeicFx'),
    },
    'viagens': {
      'programadas': l.inteiro('nrViagensProgr'),
      'realizadas': l.inteiro('nrViagensRealiz'),
      'diferenca': l.inteiro('Dif Viagens'),
    },
    'quilometragem': {
      'produtiva': l.decimal('kmProd'),
      'improdutiva': l.decimal('kmImprod'),
      'total': l.decimal('kmTotal'),
    },
  });
}

_Contribuicao? _fcv(_Linha l) {
  final data = l.dataIso('Data');
  if (data == null) return null;
  return _Contribuicao(Colecao.consolidadoDiario, data, {
    'data': data,
    'viagens': {
      'programadas': l.inteiro('programadas'),
      'realizadas': l.inteiro('realizadas'),
      'fcv_periodos': {
        'manha': {
          'programadas': l.inteiro('manha_p'),
          'realizadas': l.inteiro('manha_r'),
        },
        'tarde': {
          'programadas': l.inteiro('tarde_p'),
          'realizadas': l.inteiro('tarde_r'),
        },
        'noite': {
          'programadas': l.inteiro('noite_p'),
          'realizadas': l.inteiro('noite_r'),
        },
      },
    },
  });
}

_Contribuicao? _passageiros(_Linha l) {
  final data = l.dataDeMesEDia('Mês', 'Dia');
  if (data == null) return null;
  return _Contribuicao(Colecao.consolidadoDiario, data, {
    'data': data,
    'passageiros': {
      'catraca': l.inteiro('Catraca'),
      'antecipados': l.inteiro('Antecipados'),
      'nao_pagantes': l.inteiro('Não Pagantes'),
      'total': l.inteiro('Total Passageiros'),
    },
  });
}

_Contribuicao? _resumoFaixaHr(_Linha l) {
  final data = l.dataIso('Data');
  if (data == null) return null;
  return _Contribuicao(
    Colecao.consolidadoDiario,
    data,
    {'data': data},
    campoLista: 'resumo_faixas_horarias',
    item: {
      'hora': l.hora('Fx_Hor'),
      'faixa_label': l.texto('Fx_Hor'),
      'veiculos': l.inteiro('Nr_Veiculos'),
      'viagens': l.inteiro('Nr_Viagens'),
    },
  );
}

_Contribuicao? _resumoLinhas(_Linha l) {
  final data = l.dataIso('Data');
  if (data == null) return null;
  final linha = l.codigoDeLinha('Linha');
  return _Contribuicao(Colecao.operacaoLinhas, '${data}_L$linha', {
    'data': data,
    'linha': linha,
    'km_total': l.decimal('kmTotal'),
    'viagens_total': l.inteiro('nrViagens'),
  });
}

_Contribuicao? _partidasFaixaHr(_Linha l) {
  final data = l.dataIso('Data');
  if (data == null) return null;
  final linha = l.codigoDeLinha('Linha');
  return _Contribuicao(
    Colecao.operacaoLinhas,
    '${data}_L$linha',
    {'data': data, 'linha': linha},
    campoLista: 'faixas_horarias',
    item: {
      'hora': l.hora('Fx_Hor'),
      'faixa_label': l.texto('Fx_Hor'),
      'veiculos': l.inteiro('Nr_Veiculos'),
      'viagens': l.inteiro('Nr_Viagens'),
      'partidas_minutos': l.partidas('Partidas'),
    },
  );
}

// ---------- apoio interno ----------

/// Uma linha da tabela, acessada pelo nome da coluna.
class _Linha {
  _Linha(List<String> cabecalhos, List<String> celulas)
      : _valores = {
          for (final (i, nome) in cabecalhos.indexed) nome: celulas[i],
        };

  final Map<String, String> _valores;

  // As colunas já foram validadas antes de qualquer linha ser lida.
  String texto(String coluna) => _valores[coluna]!.trim();

  int? inteiro(String coluna) => _converter(coluna, Sanitizador.limparInteiro);

  double? decimal(String coluna) =>
      _converter(coluna, Sanitizador.limparDecimal);

  String? dataIso(String coluna) => _converter(
        coluna,
        (valor) => Sanitizador.converterDataParaIso(valor as String?),
      );

  int hora(String coluna) => _obrigatorio(
        coluna,
        _converter(coluna, Sanitizador.extrairFaixaHoraria),
      );

  List<int> partidas(String coluna) =>
      _converter(coluna, Sanitizador.interpretarPartidas);

  String codigoDeLinha(String coluna) {
    final codigo = texto(coluna);
    if (codigo.isEmpty) throw _ErroDeCelula(coluna, 'código da linha ausente');
    return codigo.padLeft(2, '0');
  }

  String? dataDeMesEDia(String colunaMes, String colunaDia) {
    try {
      return Sanitizador.converterMesEDiaParaIso(
        texto(colunaMes),
        texto(colunaDia),
      );
    } on FormatException catch (erro) {
      throw _ErroDeCelula('$colunaMes/$colunaDia', _descrever(erro));
    }
  }

  T _converter<T>(String coluna, T Function(Object?) conversor) {
    try {
      return conversor(texto(coluna));
    } on FormatException catch (erro) {
      throw _ErroDeCelula(coluna, _descrever(erro));
    }
  }

  T _obrigatorio<T extends Object>(String coluna, T? valor) {
    if (valor == null) throw _ErroDeCelula(coluna, 'valor obrigatório ausente');
    return valor;
  }

  static String _descrever(FormatException erro) =>
      '${erro.message} (valor: "${erro.source}")';
}

/// Problema de valor em uma coluna de uma linha.
class _ErroDeCelula implements Exception {
  _ErroDeCelula(this.coluna, this.problema);

  final String coluna;
  final String problema;

  String get descricao => 'Coluna "$coluna": $problema';
}

/// O que uma linha contribui: um documento inteiro ou um item de lista.
class _Contribuicao {
  const _Contribuicao(
    this.colecao,
    this.id,
    this.campos, {
    this.campoLista,
    this.item,
  });

  final Colecao colecao;
  final String id;
  final Map<String, Object?> campos;
  final String? campoLista;
  final Object? item;
}

/// Acumula as contribuições de um mesmo documento.
class _Montagem {
  _Montagem(this.colecao, this.id, this.campos);

  final Colecao colecao;
  final String id;
  final Map<String, Object?> campos;
  final Map<String, List<Object?>> listas = {};

  DocumentoParaGravar paraDocumento() => DocumentoParaGravar(
        colecao: colecao,
        id: id,
        campos: {...campos, ...listas},
      );
}
