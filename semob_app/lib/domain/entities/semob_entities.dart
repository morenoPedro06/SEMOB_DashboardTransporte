/// Camada de Domínio (DDD):
/// Entidades imutáveis e Objetos de Valor que representam o modelo de negócio
/// do Transporte Coletivo de São Caetano do Sul (SEMOB),
/// espelhando fielmente os dados estruturados no MongoDB e no HTML de referência.
library;

enum AppExecutionMode {
  /// Computador Desktop: Acessa os arquivos e o banco MongoDB diretamente na máquina local.
  desktopLocal,

  /// Dispositivo Móvel (Celular/Tablet): Atua como espelho sincronizado via Delta Sync + Cache Offline.
  mobileMirror,
}

class FleetMetrics {
  final int veiculosTotal;
  final int maxVeiculosFaixa;

  const FleetMetrics({
    required this.veiculosTotal,
    required this.maxVeiculosFaixa,
  });

  factory FleetMetrics.fromJson(Map<String, dynamic> json) {
    return FleetMetrics(
      veiculosTotal: (json['veiculos_total'] as num?)?.toInt() ?? 0,
      maxVeiculosFaixa: (json['max_veiculos_faixa'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'veiculos_total': veiculosTotal,
        'max_veiculos_faixa': maxVeiculosFaixa,
      };
}

class PeriodTrips {
  final int programadas;
  final int realizadas;

  const PeriodTrips({
    required this.programadas,
    required this.realizadas,
  });

  double get fcvPercentual =>
      programadas > 0 ? (realizadas / programadas) * 100.0 : 0.0;

  factory PeriodTrips.fromJson(Map<String, dynamic> json) {
    return PeriodTrips(
      programadas: (json['programadas'] as num?)?.toInt() ?? 0,
      realizadas: (json['realizadas'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'programadas': programadas,
        'realizadas': realizadas,
      };
}

class TripsMetrics {
  final int programadas;
  final int realizadas;
  final int diferenca;
  final PeriodTrips manha;
  final PeriodTrips tarde;
  final PeriodTrips noite;

  const TripsMetrics({
    required this.programadas,
    required this.realizadas,
    required this.diferenca,
    required this.manha,
    required this.tarde,
    required this.noite,
  });

  double get fcvPercentual =>
      programadas > 0 ? (realizadas / programadas) * 100.0 : 0.0;

  factory TripsMetrics.fromJson(Map<String, dynamic> json) {
    final fcv = (json['fcv_periodos'] as Map<String, dynamic>?) ?? {};
    final prog = (json['programadas'] as num?)?.toInt() ?? 0;
    final realiz = (json['realizadas'] as num?)?.toInt() ?? 0;
    return TripsMetrics(
      programadas: prog,
      realizadas: realiz,
      diferenca: (json['diferenca'] as num?)?.toInt() ?? (prog - realiz),
      manha: PeriodTrips.fromJson((fcv['manha'] as Map<String, dynamic>?) ?? {}),
      tarde: PeriodTrips.fromJson((fcv['tarde'] as Map<String, dynamic>?) ?? {}),
      noite: PeriodTrips.fromJson((fcv['noite'] as Map<String, dynamic>?) ?? {}),
    );
  }

  Map<String, dynamic> toJson() => {
        'programadas': programadas,
        'realizadas': realizadas,
        'diferenca': diferenca,
        'fcv_periodos': {
          'manha': manha.toJson(),
          'tarde': tarde.toJson(),
          'noite': noite.toJson(),
        },
      };
}

class MileageMetrics {
  final double produtiva;
  final double improdutiva;
  final double total;

  const MileageMetrics({
    required this.produtiva,
    required this.improdutiva,
    required this.total,
  });

  double get percentualProdutivo => total > 0 ? (produtiva / total) * 100.0 : 0.0;
  double get percentualImprodutivo => total > 0 ? (improdutiva / total) * 100.0 : 0.0;

  factory MileageMetrics.fromJson(Map<String, dynamic> json) {
    final prod = (json['produtiva'] as num?)?.toDouble() ?? 0.0;
    final improd = (json['improdutiva'] as num?)?.toDouble() ?? 0.0;
    final tot = (json['total'] as num?)?.toDouble() ?? (prod + improd);
    return MileageMetrics(
      produtiva: prod,
      improdutiva: improd,
      total: tot,
    );
  }

  Map<String, dynamic> toJson() => {
        'produtiva': produtiva,
        'improdutiva': improdutiva,
        'total': total,
      };
}

class PassengerMetrics {
  final int catraca;
  final int antecipados;
  final int naoPagantes;
  final int total;

  const PassengerMetrics({
    required this.catraca,
    required this.antecipados,
    required this.naoPagantes,
    required this.total,
  });

  int get pagantesTotal => catraca + antecipados;
  double get percentualGratuidade =>
      total > 0 ? (naoPagantes / total) * 100.0 : 0.0;

  factory PassengerMetrics.fromJson(Map<String, dynamic> json) {
    final cat = (json['catraca'] as num?)?.toInt() ?? 0;
    final ant = (json['antecipados'] as num?)?.toInt() ?? 0;
    final grat = (json['nao_pagantes'] as num?)?.toInt() ?? 0;
    final tot = (json['total'] as num?)?.toInt() ?? (cat + ant + grat);
    return PassengerMetrics(
      catraca: cat,
      antecipados: ant,
      naoPagantes: grat,
      total: tot,
    );
  }

  Map<String, dynamic> toJson() => {
        'catraca': catraca,
        'antecipados': antecipados,
        'nao_pagantes': naoPagantes,
        'total': total,
      };
}

class HourlyBandSummary {
  final int hora;
  final String faixaLabel;
  final int veiculos;
  final int viagens;
  final List<int> partidasMinutos;

  const HourlyBandSummary({
    required this.hora,
    required this.faixaLabel,
    required this.veiculos,
    required this.viagens,
    this.partidasMinutos = const [],
  });

  factory HourlyBandSummary.fromJson(Map<String, dynamic> json) {
    final rawPartidas = (json['partidas_minutos'] as List<dynamic>?) ?? [];
    return HourlyBandSummary(
      hora: (json['hora'] as num?)?.toInt() ?? 0,
      faixaLabel: (json['faixa_label'] as String?) ?? '${json['hora'] ?? 0}h',
      veiculos: (json['veiculos'] as num?)?.toInt() ?? 0,
      viagens: (json['viagens'] as num?)?.toInt() ?? 0,
      partidasMinutos: rawPartidas.map((e) => (e as num).toInt()).toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'hora': hora,
        'faixa_label': faixaLabel,
        'veiculos': veiculos,
        'viagens': viagens,
        'partidas_minutos': partidasMinutos,
      };
}

/// Agregado Raiz 1: Documento Consolidado Diário ('consolidado_diario')
class DailyConsolidatedRecord {
  final String id;
  final String dataIso; // YYYY-MM-DD
  final String diaSemana;
  final FleetMetrics frota;
  final TripsMetrics viagens;
  final MileageMetrics quilometragem;
  final PassengerMetrics passageiros;
  final List<HourlyBandSummary> resumoFaixasHorarias;
  final int syncEpochMs;
  final int versao;

  const DailyConsolidatedRecord({
    required this.id,
    required this.dataIso,
    required this.diaSemana,
    required this.frota,
    required this.viagens,
    required this.quilometragem,
    required this.passageiros,
    required this.resumoFaixasHorarias,
    required this.syncEpochMs,
    this.versao = 1,
  });

  String get dataBrFormatada {
    final parts = dataIso.split('-');
    if (parts.length == 3) {
      return '${parts[2]}/${parts[1]}';
    }
    return dataIso;
  }

  String get anoMes => dataIso.length >= 7 ? dataIso.substring(0, 7) : dataIso;

  factory DailyConsolidatedRecord.fromJson(Map<String, dynamic> json) {
    final meta = (json['metadados'] as Map<String, dynamic>?) ?? {};
    final faixasRaw = (json['resumo_faixas_horarias'] as List<dynamic>?) ?? [];

    return DailyConsolidatedRecord(
      id: (json['_id'] as String?) ?? (json['data'] as String? ?? ''),
      dataIso: (json['data'] as String?) ?? '',
      diaSemana: (json['dia_semana'] as String?) ?? '',
      frota: FleetMetrics.fromJson((json['frota'] as Map<String, dynamic>?) ?? {}),
      viagens: TripsMetrics.fromJson((json['viagens'] as Map<String, dynamic>?) ?? {}),
      quilometragem:
          MileageMetrics.fromJson((json['quilometragem'] as Map<String, dynamic>?) ?? {}),
      passageiros:
          PassengerMetrics.fromJson((json['passageiros'] as Map<String, dynamic>?) ?? {}),
      resumoFaixasHorarias: faixasRaw
          .map((item) => HourlyBandSummary.fromJson(item as Map<String, dynamic>))
          .toList(),
      syncEpochMs: (meta['sync_epoch_ms'] as num?)?.toInt() ?? 0,
      versao: (meta['versao'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toJson() => {
        '_id': id,
        'data': dataIso,
        'dia_semana': diaSemana,
        'frota': frota.toJson(),
        'viagens': viagens.toJson(),
        'quilometragem': quilometragem.toJson(),
        'passageiros': passageiros.toJson(),
        'resumo_faixas_horarias':
            resumoFaixasHorarias.map((f) => f.toJson()).toList(),
        'metadados': {
          'sync_epoch_ms': syncEpochMs,
          'versao': versao,
        },
      };
}

/// Agregado Raiz 2: Operação Detalhada por Linha ('operacao_linhas')
class BusLineOperationRecord {
  final String id; // Ex: 2026-09-01_L01
  final String dataIso;
  final String codigoLinha; // Ex: "01"
  final String nomeLinha;
  final double kmTotal;
  final int viagensTotal;
  final int maxVeiculosFaixa;
  final List<HourlyBandSummary> faixasHorarias;
  final int syncEpochMs;

  const BusLineOperationRecord({
    required this.id,
    required this.dataIso,
    required this.codigoLinha,
    required this.nomeLinha,
    required this.kmTotal,
    required this.viagensTotal,
    required this.maxVeiculosFaixa,
    required this.faixasHorarias,
    required this.syncEpochMs,
  });

  static String defaultLineName(String code) {
    const names = {
      '01': 'Linha 01 — Circular / Terminal',
      '02': 'Linha 02 — Fundação / Barcelona',
      '03': 'Linha 03 — Olímpico / Boa Vista',
      '04': 'Linha 04 — Nova Gerty / Centro',
      '05': 'Linha 05 — Santa Paula / Mauá',
      '06': 'Linha 06 — Oswaldo Cruz / Cerâmica',
      '07': 'Linha 07 — São José / Prosperidade',
      '08': 'Linha 08 — Jardim São Caetano',
    };
    return names[code.padLeft(2, '0')] ?? 'Linha $code';
  }

  factory BusLineOperationRecord.fromJson(Map<String, dynamic> json) {
    final meta = (json['metadados'] as Map<String, dynamic>?) ?? {};
    final code = ((json['linha'] as String?) ?? '01').padLeft(2, '0');
    final faixasRaw = (json['faixas_horarias'] as List<dynamic>?) ?? [];
    final faixas = faixasRaw
        .map((item) => HourlyBandSummary.fromJson(item as Map<String, dynamic>))
        .toList();

    int maxVeic = (json['max_veiculos'] as num?)?.toInt() ?? 0;
    if (maxVeic == 0 && faixas.isNotEmpty) {
      for (final f in faixas) {
        if (f.veiculos > maxVeic) maxVeic = f.veiculos;
      }
    }

    return BusLineOperationRecord(
      id: (json['_id'] as String?) ?? '${json['data']}_L$code',
      dataIso: (json['data'] as String?) ?? '',
      codigoLinha: code,
      nomeLinha: (json['nome_linha'] as String?) ?? defaultLineName(code),
      kmTotal: (json['km_total'] as num?)?.toDouble() ?? 0.0,
      viagensTotal: (json['viagens_total'] as num?)?.toInt() ?? 0,
      maxVeiculosFaixa: maxVeic,
      faixasHorarias: faixas,
      syncEpochMs: (meta['sync_epoch_ms'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        '_id': id,
        'data': dataIso,
        'linha': codigoLinha,
        'nome_linha': nomeLinha,
        'km_total': kmTotal,
        'viagens_total': viagensTotal,
        'max_veiculos': maxVeiculosFaixa,
        'faixas_horarias': faixasHorarias.map((f) => f.toJson()).toList(),
        'metadados': {
          'sync_epoch_ms': syncEpochMs,
        },
      };
}

/// Objeto de Valor para o Payload de Sincronização de Deltas
class DeltaSyncPayload {
  final int sinceEpochMs;
  final int latestEpochMs;
  final bool hasUpdates;
  final bool hasMore;
  final List<DailyConsolidatedRecord> diarioDeltas;
  final List<BusLineOperationRecord> linhasDeltas;

  const DeltaSyncPayload({
    required this.sinceEpochMs,
    required this.latestEpochMs,
    required this.hasUpdates,
    this.hasMore = false,
    required this.diarioDeltas,
    required this.linhasDeltas,
  });

  factory DeltaSyncPayload.fromJson(Map<String, dynamic> json) {
    final rawDiario = (json['consolidado_diario_deltas'] as List<dynamic>?) ?? [];
    final rawLinhas = (json['operacao_linhas_deltas'] as List<dynamic>?) ?? [];

    return DeltaSyncPayload(
      sinceEpochMs: (json['since_epoch_ms'] as num?)?.toInt() ?? 0,
      latestEpochMs: (json['latest_epoch_ms'] as num?)?.toInt() ?? 0,
      hasUpdates: (json['has_updates'] as bool?) ?? false,
      hasMore: (json['has_more'] as bool?) ?? false,
      diarioDeltas: rawDiario
          .map((e) => DailyConsolidatedRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
      linhasDeltas: rawLinhas
          .map((e) => BusLineOperationRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}