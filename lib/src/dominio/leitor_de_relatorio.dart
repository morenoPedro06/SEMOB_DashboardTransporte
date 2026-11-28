import 'tabela_bruta.dart';

/// Porta de entrada dos relatórios: transforma bytes em tabelas neutras.
///
/// Um arquivo pode trazer mais de uma tabela de dados; elas são devolvidas na
/// ordem em que aparecem. Hoje só existe o leitor de HTML; novos formatos
/// entram como novas implementações, sem alterar o restante do sistema.
abstract interface class LeitorDeRelatorio {
  List<TabelaBruta> ler(List<int> bytes);
}