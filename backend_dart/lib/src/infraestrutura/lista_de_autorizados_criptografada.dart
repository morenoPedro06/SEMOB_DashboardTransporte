import 'dart:convert';
import 'dart:io';

import '../dominio/lista_de_autorizados.dart';
import 'fernet.dart';

/// Allowlist lida de um arquivo Fernet com `{"emails":[{"email","ativo"}]}`.
class ListaDeAutorizadosCriptografada implements ListaDeAutorizados {
  ListaDeAutorizadosCriptografada._(this._emails);

  /// Lê o arquivo `.enc` e decifra com [chave]. Lança se algo estiver errado:
  /// quem chama decide se o login fica indisponível (503).
  static ListaDeAutorizadosCriptografada carregar({
    required String caminho,
    required String chave,
  }) {
    final token = File(caminho).readAsStringSync();
    return deTexto(utf8.decode(decifrarFernet(chave: chave, token: token)));
  }

  /// Interpreta o JSON já decifrado.
  static ListaDeAutorizadosCriptografada deTexto(String json) {
    final raiz = jsonDecode(json) as Map<String, Object?>;
    final emails = <String>{};
    for (final item in raiz['emails']! as List<Object?>) {
      final entrada = item! as Map<String, Object?>;
      if (entrada['ativo'] == false) continue;
      emails.add((entrada['email']! as String).trim().toLowerCase());
    }
    return ListaDeAutorizadosCriptografada._(emails);
  }

  final Set<String> _emails;

  @override
  bool estaAutorizado(String email) =>
      _emails.contains(email.trim().toLowerCase());
}
