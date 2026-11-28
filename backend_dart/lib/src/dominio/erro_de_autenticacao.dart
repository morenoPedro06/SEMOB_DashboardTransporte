/// Motivos estáveis de recusa; a camada HTTP traduz cada um em status + código.
enum CodigoErroAutenticacao {
  codigoInvalido,
  sessaoInvalida,
  sessaoExpirada,
  acessoRevogado,
  tentativasDemais,
}

/// Falha esperada de autenticação (nunca carrega detalhes internos).
class ErroDeAutenticacao implements Exception {
  const ErroDeAutenticacao(this.codigo, {this.tentarNovamenteEmSegundos});

  final CodigoErroAutenticacao codigo;

  /// Só preenchido em [CodigoErroAutenticacao.tentativasDemais].
  final int? tentarNovamenteEmSegundos;

  @override
  String toString() => 'ErroDeAutenticacao($codigo)';
}
