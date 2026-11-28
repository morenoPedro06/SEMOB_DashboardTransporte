/// Segredos e caminhos do login. Só existe se TODAS as variáveis estiverem
/// definidas; senão a API sobe com o login desligado (503), como a em Python.
class ConfiguracaoDeLogin {
  const ConfiguracaoDeLogin({
    required this.segredoDeSessao,
    required this.chaveDaAllowlist,
    required this.caminhoDaAllowlist,
    required this.chaveDoSendGrid,
    required this.remetente,
  });

  final String segredoDeSessao;
  final String chaveDaAllowlist;
  final String caminhoDaAllowlist;
  final String chaveDoSendGrid;
  final String remetente;

  static ConfiguracaoDeLogin? doAmbiente(Map<String, String> ambiente) {
    String? lido(String nome) {
      final valor = ambiente[nome]?.trim();
      return valor == null || valor.isEmpty ? null : valor;
    }

    final segredo = lido('SESSION_SECRET_KEY');
    final chave = lido('ALLOWLIST_ENCRYPTION_KEY');
    final sendGrid = lido('SENDGRID_API_KEY');
    final remetente = lido('SENDGRID_FROM_EMAIL');
    if (segredo == null ||
        chave == null ||
        sendGrid == null ||
        remetente == null) {
      return null;
    }
    return ConfiguracaoDeLogin(
      segredoDeSessao: segredo,
      chaveDaAllowlist: chave,
      caminhoDaAllowlist:
          lido('ALLOWLIST_ENCRYPTED_PATH') ?? 'segredos/emails_allowlist.enc',
      chaveDoSendGrid: sendGrid,
      remetente: remetente,
    );
  }
}

/// Configuração da API, lida das variáveis de ambiente.
class Configuracao {
  const Configuracao({
    required this.uriDoMongo,
    required this.host,
    required this.porta,
    required this.origensPermitidas,
    required this.limiteDeBytes,
    required this.limiteDeArquivos,
    this.login,
  });

  /// Lê as variáveis de ambiente; as que faltam recebem um padrão seguro.
  ///
  /// Lança [FormatException] se alguma tiver valor inválido.
  factory Configuracao.doAmbiente(Map<String, String> ambiente) {
    final origens = (ambiente['CORS_ALLOWED_ORIGINS'] ?? '')
        .split(',')
        .map((origem) => origem.trim().replaceAll(RegExp(r'/+$'), ''))
        .where((origem) => origem.isNotEmpty)
        .toList();
    if (origens.contains('*')) {
      throw const FormatException(
        "CORS_ALLOWED_ORIGINS não aceita '*': liste as origens permitidas.",
      );
    }

    return Configuracao(
      uriDoMongo: uriComBanco(
        ambiente['MONGO_URI'] ?? 'mongodb://localhost:27017/semob_scs',
        ambiente['MONGO_DB'],
      ),
      // Por padrão a API só escuta neste computador.
      host: ambiente['HOST'] ?? 'localhost',
      porta: _inteiro(ambiente, 'PORT', 8000, minimo: 1, maximo: 65535),
      origensPermitidas: origens,
      limiteDeBytes:
          _inteiro(ambiente, 'MAX_UPLOAD_MB', 20, minimo: 1) * 1024 * 1024,
      limiteDeArquivos: _inteiro(ambiente, 'MAX_UPLOAD_FILES', 20, minimo: 1),
      login: ConfiguracaoDeLogin.doAmbiente(ambiente),
    );
  }

  /// Junta `MONGO_URI` (sem banco) e `MONGO_DB`, como o `.env` do Python.
  /// Se a URI já traz o banco, ela vence.
  static String uriComBanco(String uri, String? banco) {
    final nome = banco?.trim();
    if (nome == null || nome.isEmpty) return uri;
    final inicio = uri.indexOf('://') + 3;
    final consulta = uri.indexOf('?', inicio);
    final fim = consulta == -1 ? uri.length : consulta;
    final barra = uri.indexOf('/', inicio);
    final temCaminho = barra != -1 && barra < fim && barra + 1 < fim;
    if (temCaminho) return uri;
    final base = barra != -1 && barra < fim ? uri.substring(0, barra) : uri.substring(0, fim);
    return '$base/$nome${uri.substring(fim)}';
  }

  final String uriDoMongo;
  final String host;
  final int porta;

  /// Vazio significa "só localhost em qualquer porta" (desenvolvimento).
  final List<String> origensPermitidas;
  final int limiteDeBytes;
  final int limiteDeArquivos;

  /// `null` deixa o login desligado.
  final ConfiguracaoDeLogin? login;

  static int _inteiro(
    Map<String, String> ambiente,
    String nome,
    int padrao, {
    required int minimo,
    int? maximo,
  }) {
    final texto = ambiente[nome];
    if (texto == null) return padrao;
    final valor = int.tryParse(texto);
    if (valor == null || valor < minimo || (maximo != null && valor > maximo)) {
      throw FormatException('$nome inválido: "$texto".');
    }
    return valor;
  }
}
