import 'package:semob_etl_api/src/aplicacao/servico_de_autenticacao.dart';
import 'package:semob_etl_api/src/aplicacao/token_de_sessao.dart';
import 'package:semob_etl_api/src/dominio/enviador_de_codigo.dart';
import 'package:semob_etl_api/src/dominio/lista_de_autorizados.dart';
import 'package:semob_etl_api/src/infraestrutura/codigos_pendentes_em_memoria.dart';
import 'package:semob_etl_api/src/infraestrutura/limitador_em_memoria.dart';

const emailAutorizado = 'ana@exemplo.com';

/// Relógio controlável: o teste avança o tempo sem esperar.
class RelogioFalso {
  RelogioFalso([DateTime? inicio]) : agora = inicio ?? DateTime.utc(2026, 11, 27, 12);

  DateTime agora;

  DateTime call() => agora;

  void avancar(Duration duracao) => agora = agora.add(duracao);
}

class ListaFalsa implements ListaDeAutorizados {
  ListaFalsa(this.emails);

  final Set<String> emails;

  @override
  bool estaAutorizado(String email) => emails.contains(email);
}

/// Guarda os envios; com [erro], simula falha de entrega.
class EnviadorFalso implements EnviadorDeCodigo {
  EnviadorFalso({this.erro});

  final Object? erro;
  final enviados = <({String email, String codigo})>[];

  @override
  Future<void> enviar({required String email, required String codigo}) async {
    if (erro != null) throw erro!;
    enviados.add((email: email, codigo: codigo));
  }
}

typedef CenarioDeLogin = ({
  ServicoDeAutenticacao servico,
  EnviadorFalso enviador,
  RelogioFalso relogio,
  ListaFalsa lista,
  CodigosPendentesEmMemoria pendentes,
  List<Object> erros,
});

/// Serviço real com portas falsas/em memória e código sempre `ABCD1234`.
CenarioDeLogin cenarioDeLogin({EnviadorFalso? enviador}) {
  final relogio = RelogioFalso();
  final lista = ListaFalsa({emailAutorizado});
  final erros = <Object>[];
  final envio = enviador ?? EnviadorFalso();
  final pendentes = CodigosPendentesEmMemoria();
  const janela = Duration(minutes: 10);
  LimitadorEmMemoria limite(int maximo) =>
      LimitadorEmMemoria(maximo: maximo, janela: janela, agora: relogio.call);
  final servico = ServicoDeAutenticacao(
    autorizados: lista,
    enviador: envio,
    pendentes: pendentes,
    limites: LimitesDeLogin(
      pedidoPorEmail: limite(3),
      pedidoPorIp: limite(10),
      falhaPorEmail: limite(5),
      falhaPorIp: limite(20),
    ),
    sessao: TokenDeSessao(segredo: 'segredo-de-teste'),
    registrarErro: (erro, pilha) => erros.add(erro),
    agora: relogio.call,
    gerarCodigo: () => 'ABCD1234',
  );
  return (
    servico: servico,
    enviador: envio,
    relogio: relogio,
    lista: lista,
    pendentes: pendentes,
    erros: erros,
  );
}
