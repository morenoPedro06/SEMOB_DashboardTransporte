/// Endereço da API, definido na hora de executar ou compilar:
///
/// `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000`
///
/// O padrão serve para site e desktop rodando na mesma máquina da API.
/// No emulador Android use `10.0.2.2`; no celular real, o IP do computador
/// na mesma rede Wi-Fi.
class AppConfig {
  const AppConfig._();

  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000',
  );
}
