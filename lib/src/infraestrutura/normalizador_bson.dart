import 'package:fixnum/fixnum.dart';

/// Converte o que o driver do MongoDB devolve em tipos comuns do Dart.
///
/// O driver entrega inteiros de 64 bits como [Int64], que não é um `int` e
/// não pode ser serializado em JSON. Mapas e listas são percorridos por
/// inteiro; qualquer outro valor passa sem mudança.
Object? normalizarBson(Object? valor) => switch (valor) {
      Int64 numero => numero.toInt(),
      Map<dynamic, dynamic> mapa => <String, Object?>{
          for (final entrada in mapa.entries)
            entrada.key as String: normalizarBson(entrada.value),
        },
      List<dynamic> lista => [for (final item in lista) normalizarBson(item)],
      _ => valor,
    };
