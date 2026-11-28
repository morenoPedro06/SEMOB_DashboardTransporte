import '../dominio/documento_para_gravar.dart';

/// Monta o comando de atualização do MongoDB (`$set` e `$inc`) de um documento.
///
/// Cada campo vira um caminho com ponto (`viagens.programadas`), de modo que
/// um relatório só sobrescreve o que é seu e preserva o que os outros
/// relatórios do mesmo dia já gravaram.
Map<String, Object> montarAtualizacao(
  DocumentoParaGravar documento, {
  required DateTime agora,
  required String arquivoOrigem,
}) {
  final utc = agora.toUtc();
  return <String, Object>{
    r'$set': <String, Object?>{
      ...achatarCampos(documento.campos),
      'metadados.atualizado_em': utc.toIso8601String(),
      'metadados.sync_epoch_ms': utc.millisecondsSinceEpoch,
      'metadados.ultimo_arquivo_origem': arquivoOrigem,
    },
    r'$inc': <String, Object>{'metadados.versao': 1},
  };
}

/// Converte mapas aninhados em caminhos com ponto.
///
/// Listas e valores simples são folhas: uma lista é substituída por inteiro.
Map<String, Object?> achatarCampos(
  Map<String, Object?> campos, [
  String prefixo = '',
]) {
  final achatado = <String, Object?>{};
  for (final MapEntry(:key, :value) in campos.entries) {
    final caminho = prefixo.isEmpty ? key : '$prefixo.$key';
    if (value is Map<String, Object?> && value.isNotEmpty) {
      achatado.addAll(achatarCampos(value, caminho));
    } else {
      achatado[caminho] = value;
    }
  }
  return achatado;
}
