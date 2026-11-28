import 'dart:io';

import 'package:semob_etl_api/src/infraestrutura/cofre_de_autorizados.dart';
import 'package:semob_etl_api/src/infraestrutura/fernet.dart';
import 'package:semob_etl_api/src/infraestrutura/leitor_de_arquivo_env.dart';

const _ajuda = '''
Gerencia a lista de e-mails autorizados (arquivo cifrado).

  dart run tool/autorizados.dart listar
  dart run tool/autorizados.dart adicionar <email> [nome] [cargo]
  dart run tool/autorizados.dart desativar <email>
  dart run tool/autorizados.dart reativar <email>
  dart run tool/autorizados.dart gerar-chave

Usa ALLOWLIST_ENCRYPTION_KEY e ALLOWLIST_ENCRYPTED_PATH do .env
(padrão do arquivo: segredos/emails_allowlist.enc). Reinicie a API depois.''';

void main(List<String> args) {
  if (args.isEmpty) return _sair(_ajuda);
  if (args.first == 'gerar-chave') {
    stdout.writeln('Coloque esta linha no .env (e guarde uma cópia segura):');
    stdout.writeln('ALLOWLIST_ENCRYPTION_KEY=${gerarChaveFernet()}');
    return;
  }

  final ambiente = {...lerArquivoEnv('.env'), ...Platform.environment};
  final chave = ambiente['ALLOWLIST_ENCRYPTION_KEY'];
  if (chave == null || chave.isEmpty) {
    return _sair('ALLOWLIST_ENCRYPTION_KEY ausente. Use "gerar-chave".');
  }
  final caminho =
      ambiente['ALLOWLIST_ENCRYPTED_PATH'] ?? 'segredos/emails_allowlist.enc';

  final List<Autorizado> lista;
  try {
    lista = lerCofre(caminho: caminho, chave: chave);
  } on FernetInvalidoException catch (erro) {
    return _sair('Não foi possível abrir $caminho (chave errada?): $erro');
  }

  void salvar(List<Autorizado> nova) {
    gravarCofre(caminho: caminho, chave: chave, autorizados: nova);
    stdout.writeln('Salvo em $caminho. Reinicie a API para valer.');
  }

  switch (args.first) {
    case 'listar':
      for (final a in lista) {
        stdout.writeln(
          '${a.ativo ? 'ativo  ' : 'inativo'}  ${a.email}  ${a.nome}  ${a.cargo}',
        );
      }
      stdout.writeln('${lista.length} cadastrado(s).');
    case 'adicionar' when args.length >= 2:
      salvar(
        adicionarAutorizado(
          lista,
          Autorizado(
            email: args[1].trim().toLowerCase(),
            nome: args.length > 2 ? args[2] : '',
            cargo: args.length > 3 ? args[3] : '',
          ),
        ),
      );
    case 'desativar' when args.length == 2:
    case 'reativar' when args.length == 2:
      final nova = definirAcesso(
        lista,
        args[1],
        ativo: args.first == 'reativar',
      );
      if (nova == null) return _sair('E-mail não encontrado na lista.');
      salvar(nova);
    default:
      _sair(_ajuda);
  }
}

void _sair(String mensagem) {
  stderr.writeln(mensagem);
  exitCode = 64;
}
