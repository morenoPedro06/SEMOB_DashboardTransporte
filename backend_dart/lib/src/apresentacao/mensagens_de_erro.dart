import '../dominio/relatorio_invalido_exception.dart';

/// Texto mostrado ao usuário para cada motivo de rejeição de arquivo.
String mensagemDoCodigo(CodigoErroRelatorio codigo) => switch (codigo) {
      CodigoErroRelatorio.semTabelaDeDados =>
        'O arquivo não contém nenhuma tabela de dados.',
      CodigoErroRelatorio.semCabecalhos =>
        'Não foi possível identificar os cabeçalhos da tabela.',
      CodigoErroRelatorio.inconsistenciasAcimaDoLimite =>
        'O arquivo tem linhas inconsistentes demais para ser importado '
            'com segurança.',
      CodigoErroRelatorio.colunasAusentes =>
        'O arquivo não tem todas as colunas esperadas para este tipo de '
            'relatório.',
    };
