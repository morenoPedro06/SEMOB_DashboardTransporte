class Sanitizador {
  // Construtor privado: a classe só agrupa funções estáticas.
  const Sanitizador._();

  // ---------- decimais ----------
  static final _decimalBr = RegExp(r'^-?(\d{1,3}(\.\d{3})+|\d+)(,\d+)?$');

  static double? limparDecimal(Object? valor) => switch (valor) {
        null => null,
        num n => n.toDouble(),
        String s => _decimalDeTexto(s),
        _ => throw ArgumentError.value(valor, 'valor', 'Tipo não suportado'),
      };

  static double? _decimalDeTexto(String texto) {
    final limpo = texto.trim();
    if (limpo.isEmpty) return null;
    if (!_decimalBr.hasMatch(limpo)) {
      throw FormatException('Decimal fora do formato brasileiro', texto);
    }
    return double.parse(limpo.replaceAll('.', '').replaceAll(',', '.'));
  }

  // ---------- inteiros ----------
  static final _inteiroBr = RegExp(r'^-?(\d{1,3}(\.\d{3})+|\d+)$');

  static int? limparInteiro(Object? valor) => switch (valor) {
        null => null,
        int n => n,
        double d when d.isFinite && d == d.truncateToDouble() => d.toInt(),
        double d => throw FormatException('Número com parte fracionária', d),
        String s => _inteiroDeTexto(s),
        _ => throw ArgumentError.value(valor, 'valor', 'Tipo não suportado'),
      };

  static int? _inteiroDeTexto(String texto) {
    final limpo = texto.trim();
    if (limpo.isEmpty) return null;
    if (!_inteiroBr.hasMatch(limpo)) {
      throw FormatException('Inteiro fora do formato brasileiro', texto);
    }
    return int.parse(limpo.replaceAll('.', ''));
  }

  // ---------- datas ----------
  static final _dataBr = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$');
  static final _dataIso = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  static String? converterDataParaIso(String? texto) {
    final limpo = texto?.trim() ?? '';
    if (limpo.isEmpty || _ehRodape(limpo)) return null;

    final br = _dataBr.firstMatch(limpo);
    if (br != null) {
      return _montarIso(
        int.parse(br.group(3)!),
        int.parse(br.group(2)!),
        int.parse(br.group(1)!),
        limpo,
      );
    }
    final iso = _dataIso.firstMatch(limpo);
    if (iso != null) {
      return _montarIso(
        int.parse(iso.group(1)!),
        int.parse(iso.group(2)!),
        int.parse(iso.group(3)!),
        limpo,
      );
    }
    throw FormatException(
      'Data fora dos formatos DD/MM/AAAA ou AAAA-MM-DD',
      texto,
    );
  }

  static bool _ehRodape(String texto) =>
      texto.toUpperCase().startsWith('TOTAL');

  static String _montarIso(int ano, int mes, int dia, String origem) {
    // DateTime "rola" datas inexistentes (31/02 vira março),
    // então comparamos o resultado de volta com a entrada.
    final data = DateTime.utc(ano, mes, dia);
    if (data.year != ano || data.month != mes || data.day != dia) {
      throw FormatException('Data inexistente no calendário', origem);
    }
    final mm = mes.toString().padLeft(2, '0');
    final dd = dia.toString().padLeft(2, '0');
    return '${ano.toString().padLeft(4, '0')}-$mm-$dd';
  }

  // ---------- faixa horária ----------
  static final _faixaHoraria =
      RegExp(r'^(\d{1,2})\s*(?:hs?)?$', caseSensitive: false);

  static int? extrairFaixaHoraria(Object? valor) => switch (valor) {
        null => null,
        int n => _validarHora(n),
        String s => _faixaDeTexto(s),
        _ => throw ArgumentError.value(valor, 'valor', 'Tipo não suportado'),
      };

  static int? _faixaDeTexto(String texto) {
    final limpo = texto.trim();
    if (limpo.isEmpty) return null;
    final casamento = _faixaHoraria.firstMatch(limpo);
    if (casamento == null) {
      throw FormatException('Faixa horária fora do formato', texto);
    }
    return _validarHora(int.parse(casamento.group(1)!));
  }

  static int _validarHora(int hora) {
    if (hora < 0 || hora > 23) {
      throw FormatException('Hora fora do intervalo de 0 a 23', hora);
    }
    return hora;
  }

  // ---------- partidas ----------
  static final _soDigitos = RegExp(r'^\d+$');

  static List<int> interpretarPartidas(Object? valor) => switch (valor) {
        null => <int>[],
        String s => _partidasDeTexto(s),
        List<Object?> lista => [for (final item in lista) _partidaDe(item)],
        _ => throw ArgumentError.value(valor, 'valor', 'Tipo não suportado'),
      };

  static List<int> _partidasDeTexto(String texto) {
    final limpo = texto.trim();
    if (limpo.isEmpty) return <int>[];
    return [for (final parte in limpo.split('>')) _partidaDe(parte)];
  }

  static int _partidaDe(Object? item) => switch (item) {
        int n when n >= 0 => n,
        String s when _soDigitos.hasMatch(s.trim()) => int.parse(s.trim()),
        _ => throw FormatException('Partida inválida', item),
      };

        // ---------- data dividida em mês e dia ----------
  static final _mesIso = RegExp(r'^(\d{4})-(\d{2})$');

  /// Monta a data ISO (AAAA-MM-DD) a partir de colunas separadas de mês
  /// ("2026-08") e dia ("01"), como no relatório de passageiros.
  /// Devolve `null` para rodapés ("Total Mês") ou dia ausente.
  static String? converterMesEDiaParaIso(String? mes, String? dia) {
    final diaLimpo = dia?.trim() ?? '';
    if (diaLimpo.isEmpty || _ehRodape(diaLimpo)) return null;

    final casamento = _mesIso.firstMatch(mes?.trim() ?? '');
    if (casamento == null) {
      throw FormatException('Mês fora do formato AAAA-MM', mes);
    }
    final numeroDoDia = int.tryParse(diaLimpo);
    if (numeroDoDia == null) {
      throw FormatException('Dia fora do formato numérico', dia);
    }
    return _montarIso(
      int.parse(casamento.group(1)!),
      int.parse(casamento.group(2)!),
      numeroDoDia,
      '$mes-$dia',
    );
  }
}