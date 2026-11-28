/// Motivos estáveis de rejeição de um arquivo inteiro.
/// O texto exibido ao usuário é decidido pela camada de apresentação.
enum CodigoErroRelatorio {
  semTabelaDeDados,
  semCabecalhos,
  inconsistenciasAcimaDoLimite,
  colunasAusentes,
}

/// O arquivo como um todo não pode ser aproveitado.
class RelatorioInvalidoException implements Exception {
  const RelatorioInvalidoException(this.codigo, this.detalhe);

  final CodigoErroRelatorio codigo;

  /// Diagnóstico técnico, para log e depuração.
  final String detalhe;

  @override
  String toString() => 'RelatorioInvalidoException(${codigo.name}): $detalhe';
}