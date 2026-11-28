import 'dart:math' as math;

/// Uma página da sincronização incremental: o que mudou desde um instante.
///
/// Todos os documentos de uma mesma gravação compartilham o mesmo instante
/// (`metadados.sync_epoch_ms`). O cursor [ultimoEpochMs] é o ponto a partir do
/// qual o app deve pedir a próxima página.
class PaginaDeDeltas {
  PaginaDeDeltas._({
    required this.desdeEpochMs,
    required this.ultimoEpochMs,
    required this.temMais,
    required List<Map<String, Object?>> consolidadoDiario,
    required List<Map<String, Object?>> operacaoLinhas,
  })  : consolidadoDiario = List.unmodifiable(consolidadoDiario),
        operacaoLinhas = List.unmodifiable(operacaoLinhas);

  /// Calcula o cursor com segurança contra perda de documentos.
  ///
  /// [tetosDeCursor] traz, para cada coleção que devolveu uma página cheia, o
  /// instante do último grupo entregue. Se existir algum, o cursor para no
  /// menor deles: passar dali faria o app pular os documentos que ainda faltam
  /// naquela coleção. Repetir documentos é inofensivo (o app regrava por
  /// `_id`); perdê-los não seria.
  factory PaginaDeDeltas.montar({
    required int desdeEpochMs,
    required List<Map<String, Object?>> consolidadoDiario,
    required List<Map<String, Object?>> operacaoLinhas,
    List<int> tetosDeCursor = const [],
  }) {
    final temMais = tetosDeCursor.isNotEmpty;
    final ultimo = temMais
        ? tetosDeCursor.reduce(math.min)
        : [
            desdeEpochMs,
            for (final doc in [...consolidadoDiario, ...operacaoLinhas])
              epochDe(doc, desdeEpochMs),
          ].reduce(math.max);

    return PaginaDeDeltas._(
      desdeEpochMs: desdeEpochMs,
      ultimoEpochMs: ultimo,
      temMais: temMais,
      consolidadoDiario: consolidadoDiario,
      operacaoLinhas: operacaoLinhas,
    );
  }

  /// Instante de gravação de um documento, ou [padrao] se ele não tiver.
  static int epochDe(Map<String, Object?> documento, int padrao) {
    final metadados = documento['metadados'];
    if (metadados is Map && metadados['sync_epoch_ms'] is int) {
      return metadados['sync_epoch_ms'] as int;
    }
    return padrao;
  }

  final int desdeEpochMs;
  final int ultimoEpochMs;
  final bool temMais;
  final List<Map<String, Object?>> consolidadoDiario;
  final List<Map<String, Object?>> operacaoLinhas;

  bool get temAtualizacoes =>
      consolidadoDiario.isNotEmpty || operacaoLinhas.isNotEmpty;
}
