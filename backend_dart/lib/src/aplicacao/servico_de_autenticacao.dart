import 'dart:math';

import '../dominio/enviador_de_codigo.dart';
import '../dominio/erro_de_autenticacao.dart';
import '../dominio/limitador_de_tentativas.dart';
import '../dominio/lista_de_autorizados.dart';
import '../dominio/repositorio_de_codigos_pendentes.dart';
import 'token_de_sessao.dart';

/// Código emitido que ainda precisa ser enviado por e-mail.
class EntregaDeCodigo {
  const EntregaDeCodigo({required this.email, required this.codigo});

  final String email;
  final String codigo;
}

/// Os quatro limites do login (janela de 10 minutos, ver `.env`/Python).
class LimitesDeLogin {
  const LimitesDeLogin({
    required this.pedidoPorEmail,
    required this.pedidoPorIp,
    required this.falhaPorEmail,
    required this.falhaPorIp,
  });

  final LimitadorDeTentativas pedidoPorEmail;
  final LimitadorDeTentativas pedidoPorIp;
  final LimitadorDeTentativas falhaPorEmail;
  final LimitadorDeTentativas falhaPorIp;
}

/// Login por código de 8 caracteres enviado por e-mail.
///
/// Regras herdadas da API em Python: resposta idêntica para e-mail
/// cadastrado ou não (anti-enumeração), limites checados ANTES de olhar o
/// código, código de uso único e sessão sem estado.
class ServicoDeAutenticacao {
  ServicoDeAutenticacao({
    required this.autorizados,
    required this.enviador,
    required this.pendentes,
    required this.limites,
    required this.sessao,
    required this.registrarErro,
    DateTime Function()? agora,
    String Function()? gerarCodigo,
  })  : _agora = agora ?? DateTime.now,
        _gerarCodigo = gerarCodigo ?? gerarCodigoDeLogin;

  static const validadeDoCodigo = Duration(minutes: 10);

  final ListaDeAutorizados autorizados;
  final EnviadorDeCodigo enviador;
  final RepositorioDeCodigosPendentes pendentes;
  final LimitesDeLogin limites;
  final TokenDeSessao sessao;
  final void Function(Object erro, StackTrace pilha) registrarErro;
  final DateTime Function() _agora;
  final String Function() _gerarCodigo;

  /// Etapa 1. Devolve a entrega a fazer, ou `null` se o e-mail não está
  /// autorizado — quem chama nunca deve deixar isso transparecer.
  EntregaDeCodigo? solicitarCodigo(String email, {String? ip}) {
    final normalizado = normalizarEmail(email);
    final chaveEmail = 'email:$normalizado';
    final chaveIp = ip == null ? null : 'ip:$ip';

    _garantirLivre(limites.pedidoPorEmail, chaveEmail);
    if (chaveIp != null) _garantirLivre(limites.pedidoPorIp, chaveIp);
    limites.pedidoPorEmail.registrar(chaveEmail);
    if (chaveIp != null) limites.pedidoPorIp.registrar(chaveIp);

    if (!autorizados.estaAutorizado(normalizado)) return null;

    final codigo = _gerarCodigo();
    pendentes.guardar(
      normalizado,
      codigo,
      expiraEm: _agora().add(validadeDoCodigo),
    );
    return EntregaDeCodigo(email: normalizado, codigo: codigo);
  }

  /// Roda DEPOIS da resposta HTTP e nunca lança: sem e-mail entregue, o
  /// código não serve para nada e é descartado (se ainda for o mesmo).
  Future<void> enviarCodigo(EntregaDeCodigo entrega) async {
    try {
      await enviador.enviar(email: entrega.email, codigo: entrega.codigo);
    } on Object catch (erro, pilha) {
      registrarErro(erro, pilha);
      pendentes.descartar(entrega.email, codigo: entrega.codigo);
    }
  }

  /// Etapa 2. Devolve o token de sessão ou lança [ErroDeAutenticacao].
  String verificarCodigo(String email, String codigo, {String? ip}) {
    final normalizado = normalizarEmail(email);
    final chaveEmail = 'email:$normalizado';
    final chaveIp = ip == null ? null : 'ip:$ip';

    // Bloqueado é bloqueado: nem um palpite certo passa.
    _garantirLivre(limites.falhaPorEmail, chaveEmail);
    if (chaveIp != null) _garantirLivre(limites.falhaPorIp, chaveIp);

    final agora = _agora();
    final valido = pendentes.consumirSeValido(
      normalizado,
      codigo.trim().toUpperCase(),
      agora: agora,
    );
    if (!valido) {
      limites.falhaPorEmail.registrar(chaveEmail);
      if (chaveIp != null) limites.falhaPorIp.registrar(chaveIp);
      if (limites.falhaPorEmail.estaBloqueado(chaveEmail)) {
        pendentes.descartar(normalizado);
      }
      throw const ErroDeAutenticacao(CodigoErroAutenticacao.codigoInvalido);
    }

    limites.falhaPorEmail.zerar(chaveEmail);
    return sessao.emitir(normalizado, agora);
  }

  /// Devolve o e-mail da sessão se ela ainda vale e o acesso não foi revogado.
  String verificarSessao(String token) {
    final email = sessao.verificar(token, _agora());
    if (!autorizados.estaAutorizado(email)) {
      throw const ErroDeAutenticacao(CodigoErroAutenticacao.acessoRevogado);
    }
    return email;
  }

  void _garantirLivre(LimitadorDeTentativas limitador, String chave) {
    if (limitador.estaBloqueado(chave)) {
      throw ErroDeAutenticacao(
        CodigoErroAutenticacao.tentativasDemais,
        tentarNovamenteEmSegundos: limitador.segundosAteLiberar(chave),
      );
    }
  }
}

String normalizarEmail(String email) => email.trim().toLowerCase();

const _alfabeto = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';

/// 8 caracteres A-Z/0-9 sorteados com gerador criptográfico.
String gerarCodigoDeLogin() {
  final sorteio = Random.secure();
  return List.generate(8, (_) => _alfabeto[sorteio.nextInt(_alfabeto.length)])
      .join();
}
