import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:pointycastle/export.dart';

/// Falha ao decifrar: chave errada, token adulterado ou formato inválido.
class FernetInvalidoException implements Exception {
  const FernetInvalidoException(this.motivo);

  final String motivo;

  @override
  String toString() => 'FernetInvalidoException: $motivo';
}

/// Decifra tokens Fernet (a mesma especificação da lib `cryptography` do
/// Python): `0x80 | timestamp(8) | iv(16) | AES-128-CBC/PKCS7 | HMAC(32)`.
/// A chave tem 32 bytes em base64url: 16 de assinatura + 16 de cifra.
List<int> decifrarFernet({required String chave, required String token}) {
  final bytesDaChave = _base64(chave);
  if (bytesDaChave.length != 32) {
    throw const FernetInvalidoException('chave deve ter 32 bytes');
  }
  final dados = _base64(token);
  if (dados.length < 1 + 8 + 16 + 32 || dados.first != 0x80) {
    throw const FernetInvalidoException('formato de token inválido');
  }

  final assinatura = dados.sublist(dados.length - 32);
  final corpo = dados.sublist(0, dados.length - 32);
  final esperada =
      Hmac(sha256, bytesDaChave.sublist(0, 16)).convert(corpo).bytes;
  if (!_iguais(esperada, assinatura)) {
    throw const FernetInvalidoException('assinatura não confere');
  }

  final iv = Uint8List.fromList(corpo.sublist(9, 25));
  final cifrado = Uint8List.fromList(corpo.sublist(25));
  if (cifrado.isEmpty || cifrado.length % 16 != 0) {
    throw const FernetInvalidoException('tamanho de cifra inválido');
  }
  final cifra = PaddedBlockCipherImpl(
    PKCS7Padding(),
    CBCBlockCipher(AESEngine()),
  )..init(
      false,
      PaddedBlockCipherParameters<ParametersWithIV<KeyParameter>, Null>(
        ParametersWithIV(
          KeyParameter(Uint8List.fromList(bytesDaChave.sublist(16))),
          iv,
        ),
        null,
      ),
    );
  try {
    return cifra.process(cifrado);
  } on ArgumentError {
    throw const FernetInvalidoException('preenchimento inválido');
  }
}

Uint8List _base64(String texto) {
  try {
    return Uint8List.fromList(base64Url.decode(base64Url.normalize(texto.trim())));
  } on FormatException {
    throw const FernetInvalidoException('base64 inválido');
  }
}

bool _iguais(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diferenca = 0;
  for (var i = 0; i < a.length; i++) {
    diferenca |= a[i] ^ b[i];
  }
  return diferenca == 0;
}

/// Cifra [texto] no formato Fernet (o inverso de [decifrarFernet]).
///
/// [agora] e [iv] existem para os testes serem reproduzíveis; em uso normal
/// o IV é sorteado com gerador criptográfico.
String cifrarFernet({
  required String chave,
  required List<int> texto,
  DateTime? agora,
  List<int>? iv,
}) {
  final bytesDaChave = _base64(chave);
  if (bytesDaChave.length != 32) {
    throw const FernetInvalidoException('chave deve ter 32 bytes');
  }
  final vetor = Uint8List.fromList(iv ?? _sortear(16));
  if (vetor.length != 16) {
    throw const FernetInvalidoException('IV deve ter 16 bytes');
  }
  final segundos = (agora ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000;
  final carimbo = ByteData(8)..setUint64(0, segundos);

  final cifra = PaddedBlockCipherImpl(
    PKCS7Padding(),
    CBCBlockCipher(AESEngine()),
  )..init(
      true,
      PaddedBlockCipherParameters<ParametersWithIV<KeyParameter>, Null>(
        ParametersWithIV(
          KeyParameter(Uint8List.fromList(bytesDaChave.sublist(16))),
          vetor,
        ),
        null,
      ),
    );
  final corpo = <int>[
    0x80,
    ...carimbo.buffer.asUint8List(),
    ...vetor,
    ...cifra.process(Uint8List.fromList(texto)),
  ];
  final assinatura =
      Hmac(sha256, bytesDaChave.sublist(0, 16)).convert(corpo).bytes;
  return base64Url.encode([...corpo, ...assinatura]);
}

/// Chave Fernet nova (32 bytes aleatórios em base64url).
String gerarChaveFernet() => base64Url.encode(_sortear(32));

List<int> _sortear(int tamanho) {
  final sorteio = Random.secure();
  return List.generate(tamanho, (_) => sorteio.nextInt(256));
}
