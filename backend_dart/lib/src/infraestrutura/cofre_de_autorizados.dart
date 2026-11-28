import 'dart:convert';
import 'dart:io';

import 'fernet.dart';

/// Uma pessoa com (ou que já teve) acesso ao painel.
class Autorizado {
  const Autorizado({
    required this.email,
    this.nome = '',
    this.cargo = '',
    this.ativo = true,
  });

  factory Autorizado.deJson(Map<String, Object?> json) => Autorizado(
        email: (json['email']! as String).trim().toLowerCase(),
        nome: (json['nome'] as String?) ?? '',
        cargo: (json['cargo'] as String?) ?? '',
        ativo: json['ativo'] != false,
      );

  final String email;
  final String nome;
  final String cargo;
  final bool ativo;

  Autorizado copiarCom({String? nome, String? cargo, bool? ativo}) =>
      Autorizado(
        email: email,
        nome: nome ?? this.nome,
        cargo: cargo ?? this.cargo,
        ativo: ativo ?? this.ativo,
      );

  Map<String, Object?> paraJson() =>
      {'email': email, 'nome': nome, 'cargo': cargo, 'ativo': ativo};
}

/// Adiciona (ou atualiza e reativa) a pessoa de mesmo e-mail.
List<Autorizado> adicionarAutorizado(
  List<Autorizado> lista,
  Autorizado novo,
) {
  final existe = lista.any((a) => a.email == novo.email);
  if (!existe) return [...lista, novo];
  return [
    for (final a in lista)
      if (a.email == novo.email)
        a.copiarCom(
          nome: novo.nome.isEmpty ? null : novo.nome,
          cargo: novo.cargo.isEmpty ? null : novo.cargo,
          ativo: true,
        )
      else
        a,
  ];
}

/// Liga ou desliga o acesso; devolve `null` se o e-mail não está na lista.
List<Autorizado>? definirAcesso(
  List<Autorizado> lista,
  String email, {
  required bool ativo,
}) {
  final alvo = email.trim().toLowerCase();
  if (!lista.any((a) => a.email == alvo)) return null;
  return [
    for (final a in lista) a.email == alvo ? a.copiarCom(ativo: ativo) : a,
  ];
}

/// Lê o arquivo cifrado. Arquivo inexistente vira lista vazia (primeiro uso).
List<Autorizado> lerCofre({required String caminho, required String chave}) {
  final arquivo = File(caminho);
  if (!arquivo.existsSync()) return [];
  final json = jsonDecode(
    utf8.decode(
      decifrarFernet(chave: chave, token: arquivo.readAsStringSync()),
    ),
  ) as Map<String, Object?>;
  return [
    for (final item in json['emails']! as List<Object?>)
      Autorizado.deJson(item! as Map<String, Object?>),
  ];
}

/// Grava cifrado. Escreve num arquivo temporário e renomeia, para uma
/// falha no meio nunca deixar a lista corrompida.
void gravarCofre({
  required String caminho,
  required String chave,
  required List<Autorizado> autorizados,
}) {
  final texto = jsonEncode({
    'emails': [for (final a in autorizados) a.paraJson()],
  });
  final destino = File(caminho);
  destino.parent.createSync(recursive: true);
  final temporario = File('$caminho.tmp')
    ..writeAsStringSync(cifrarFernet(chave: chave, texto: utf8.encode(texto)));
  temporario.renameSync(caminho);
}
