import 'package:shelf/shelf.dart';

final _origemDeDesenvolvimento = RegExp(
  r'^https?://(localhost|127\.0\.0\.1)(:\d{1,5})?$',
);

/// CORS só vale para navegadores (o Flutter web e outros sites).
///
/// Sem [origensPermitidas], aceita apenas localhost em qualquer porta, que é
/// o que `flutter run -d chrome` usa. Nunca libera `*`.
Middleware middlewareDeCors({List<String> origensPermitidas = const []}) {
  bool permitida(String origem) => origensPermitidas.isEmpty
      ? _origemDeDesenvolvimento.hasMatch(origem)
      : origensPermitidas.contains(origem);

  return (Handler interno) => (Request request) async {
        final origem = request.headers['origin'];
        final liberados = <String, String>{
          if (origem != null && permitida(origem)) ...{
            'access-control-allow-origin': origem,
            'vary': 'Origin',
          },
        };

        if (request.method == 'OPTIONS' && liberados.isNotEmpty) {
          return Response(
            204,
            headers: {
              ...liberados,
              'access-control-allow-methods': 'GET, POST',
              'access-control-allow-headers':
                  'Authorization, Content-Type, Accept',
              'access-control-max-age': '600',
            },
          );
        }
        final resposta = await interno(request);
        return resposta.change(headers: liberados);
      };
}
