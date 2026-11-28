import 'dart:io';

/// Lê um arquivo `.env` (`CHAVE=valor`, `#` comenta, aspas opcionais).
///
/// Arquivo ausente vira mapa vazio. O que já existe no ambiente do sistema
/// tem prioridade, então produção não depende do arquivo.
Map<String, String> lerArquivoEnv(String caminho) {
  final arquivo = File(caminho);
  if (!arquivo.existsSync()) return {};
  return interpretarEnv(arquivo.readAsStringSync());
}

Map<String, String> interpretarEnv(String texto) {
  final valores = <String, String>{};
  final linha = RegExp(r'^\s*(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)\s*=(.*)$');
  for (final bruta in texto.split(RegExp(r'\r?\n'))) {
    if (bruta.trimLeft().startsWith('#')) continue;
    final achado = linha.firstMatch(bruta);
    if (achado == null) continue;
    var valor = achado.group(2)!.trim();
    final aspas = valor.length >= 2 &&
        (valor.startsWith('"') && valor.endsWith('"') ||
            valor.startsWith("'") && valor.endsWith("'"));
    if (aspas) valor = valor.substring(1, valor.length - 1);
    valores[achado.group(1)!] = valor;
  }
  return valores;
}
