/// Converte "2026-09" em "Set/2026" — usado em qualquer lugar que mostre
/// meses disponíveis na base (seletor de comparação, cabeçalhos).
String monthLabelPtBr(String anoMes) {
  const names = [
    'Jan', 'Fev', 'Mar', 'Abr', 'Mai', 'Jun',
    'Jul', 'Ago', 'Set', 'Out', 'Nov', 'Dez',
  ];
  final parts = anoMes.split('-');
  if (parts.length != 2) return anoMes;
  final year = parts[0];
  final monthIndex = int.tryParse(parts[1]);
  if (monthIndex == null || monthIndex < 1 || monthIndex > 12) return anoMes;
  return '${names[monthIndex - 1]}/$year';
}
