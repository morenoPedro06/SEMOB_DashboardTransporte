import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../dominio/erro_de_autenticacao.dart';

/// Token de sessão sem estado, compatível com o da API em Python:
/// `base64url(email).expira_em_segundos.hmacSha256Hex("email:expira_em")`.
class TokenDeSessao {
  TokenDeSessao({
    required String segredo,
    this.validade = const Duration(days: 90),
  }) : _chave = utf8.encode(segredo);

  final List<int> _chave;
  final Duration validade;

  String emitir(String email, DateTime agora) {
    final expiraEm = agora.millisecondsSinceEpoch ~/ 1000 + validade.inSeconds;
    final codificado = base64Url.encode(utf8.encode(email));
    return '$codificado.$expiraEm.${_assinar(email, expiraEm)}';
  }

  /// Devolve o e-mail da sessão ou lança [ErroDeAutenticacao].
  String verificar(String token, DateTime agora) {
    const invalida = ErroDeAutenticacao(CodigoErroAutenticacao.sessaoInvalida);
    final partes = token.trim().split('.');
    if (partes.length != 3) throw invalida;

    final String email;
    final int? expiraEm;
    try {
      email = utf8.decode(base64Url.decode(partes[0]));
      expiraEm = int.tryParse(partes[1]);
    } on FormatException {
      throw invalida;
    }
    if (expiraEm == null) throw invalida;
    if (!_iguais(_assinar(email, expiraEm), partes[2])) throw invalida;
    if (agora.millisecondsSinceEpoch / 1000 > expiraEm) {
      throw const ErroDeAutenticacao(CodigoErroAutenticacao.sessaoExpirada);
    }
    return email;
  }

  String _assinar(String email, int expiraEm) =>
      Hmac(sha256, _chave).convert(utf8.encode('$email:$expiraEm')).toString();

  /// Comparação em tempo constante (não vaza onde as strings diferem).
  static bool _iguais(String a, String b) {
    if (a.length != b.length) return false;
    var diferenca = 0;
    for (var i = 0; i < a.length; i++) {
      diferenca |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diferenca == 0;
  }
}
