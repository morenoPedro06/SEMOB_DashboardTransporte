import 'package:flutter/material.dart';
import 'app.dart';

/// Entrypoint fino — toda a montagem fica em app.dart. Quando os arquivos
/// reais de domínio/infraestrutura chegarem, a inicialização do repositório
/// (hoje feita em main.dart) deve virar um bootstrap() aqui, antes do
/// runApp — ver skill app-startup-and-bootstrap.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SemobMonitoringApp());
}
