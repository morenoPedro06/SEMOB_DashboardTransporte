import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/auth/auth_ports.dart';

/// Guarda o token de sessão nas preferências do aparelho.
///
/// Para um protótipo basta. Em produção, o ideal é o armazenamento seguro
/// do sistema (Keychain/Keystore), por exemplo com `flutter_secure_storage`.
class PrefsSessionStore implements ISessionStore {
  static const _key = 'semob_session_token_v1';

  @override
  Future<String?> read() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key);
  }

  @override
  Future<void> save(String sessionToken) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, sessionToken);
  }

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
