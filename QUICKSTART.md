# SEMOB — Quick Start

Projeto em duas pastas: `backend_dart/` (API) e `semob_app/` (Flutter).

## 1. Pré-requisitos
- Dart SDK 3.x e Flutter (`flutter doctor` sem erros para o alvo desejado).
- Um MongoDB acessível (Atlas ou local).
- Conta SendGrid com remetente verificado (envia o código de login).

## 2. Configurar o backend
```
cd backend_dart
dart pub get
(crie o arquivo .env nesta pasta)
```
Variáveis do `.env` (nunca vá para o Git):
`MONGO_URI`, `MONGO_DB`, `SESSION_SECRET_KEY`, `ALLOWLIST_ENCRYPTION_KEY`,
`SENDGRID_API_KEY`, `SENDGRID_FROM_EMAIL`, opcional `HOST`/`PORT`.

Gerenciar quem pode entrar (rode na pasta `backend_dart`; reinicie a API depois):
```
dart run tool/autorizados.dart gerar-chave                      (uma vez; cole a chave no .env)
dart run tool/autorizados.dart adicionar voce@exemplo.com "Seu Nome" "Cargo"
dart run tool/autorizados.dart listar
dart run tool/autorizados.dart desativar voce@exemplo.com
dart run tool/autorizados.dart reativar voce@exemplo.com
```

## 3. Rodar o backend
```
dart run bin/semob_etl_api.dart
```
Sobe em `http://localhost:8000`. Testes: `dart test`.

## 4. Rodar o front
```
cd semob_app
flutter pub get
```
| Alvo | Comando |
|---|---|
| Site | `flutter run -d chrome` |
| Windows (.exe) | `flutter run -d windows` / `flutter build windows` |
| Emulador Android | `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000` |
| Celular real | backend com `set HOST=0.0.0.0`; `flutter run --dart-define=API_BASE_URL=http://IP_DO_PC:8000` |
| APK | `flutter build apk --dart-define=API_BASE_URL=http://IP_DO_PC:8000` |

## 5. Usar
1. Informe seu e-mail (deve estar na lista) → receba o código de 8 caracteres.
2. Digite o código. A sessão dura 90 dias.
3. Aba de importação: toque no “+”, escolha os relatórios `.html` (Resumo Geral, FCV e Passageiros de cada mês); o painel sincroniza sozinho.
4. Para TV/projetor, use o ícone de tela cheia no cabeçalho (modo apresentação); `Esc` sai.

## Problemas comuns
- Porta 8000 ocupada: `netstat -ano | findstr :8000` e `taskkill /PID <pid> /F`.
- Erro de TLS ao conectar no Mongo Atlas: adicione seu IP atual em Network Access no Atlas.
- KPIs com “—”: faltam relatórios importados (Resumo Geral e FCV do mês).
- Login sem e-mail: confira `SENDGRID_*` e o remetente verificado.
- Celular não conecta: mesma rede Wi-Fi, firewall liberando a porta 8000.
