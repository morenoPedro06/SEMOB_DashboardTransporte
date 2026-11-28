# Guia do Back-end — SEMOB ETL API (Dart)

Documento para a equipe (inclusive o time do front) entender **o que o back-end faz, como o código está organizado e por que tomamos cada decisão**. A API é a reescrita em Dart da versão original em Python (FastAPI + MongoDB).

> Estado atual: ingestão de relatórios, sincronização por deltas e login por e-mail estão prontos e testados. WebSocket, rotas de análise e a pasta monitorada (hot folder) ainda não foram portados (ver [Pendências](#10-pendências-e-limitações-conhecidas)).

---

## 1. O que a API faz

1. **Ingere** relatórios HTML do SmartReport (envio de arquivos), valida, transforma em documentos e grava no MongoDB.
2. **Sincroniza**: o app pergunta "o que mudou desde o instante X?" e recebe só os documentos novos ou alterados (deltas), em páginas.
3. **Autentica** pessoas autorizadas: o usuário informa o e-mail, recebe um código de 8 caracteres e troca por um token de sessão. A ingestão exige esse token.

```mermaid
flowchart LR
  A[Painel / App Flutter] -- HTTP JSON --> B[API Dart - shelf]
  B --> C[(MongoDB)]
  B -- código de login --> D[SendGrid - e-mail]
```

---

## 2. Arquitetura em camadas (DDD)

O código segue **Domain-Driven Design** com a regra de dependência: **as camadas externas conhecem as internas, nunca o contrário**.

```mermaid
flowchart TB
  AP[apresentacao: HTTP, rotas, erros, CORS, config] --> APL[aplicacao: casos de uso]
  APL --> DOM[dominio: regras e portas]
  INF[infraestrutura: Mongo, SendGrid, Fernet, memória] --> DOM
  BIN[bin: raiz de composição] --> AP
  BIN --> INF
```

| Camada | Pasta | Responsabilidade | Pode importar |
|---|---|---|---|
| Domínio | `lib/src/dominio/` | Regras de negócio puras e **portas** (`abstract interface class`) | Só o próprio domínio |
| Aplicação | `lib/src/aplicacao/` | Casos de uso que orquestram o domínio | Domínio |
| Infraestrutura | `lib/src/infraestrutura/` | Implementações concretas das portas (banco, e-mail, criptografia) | Domínio |
| Apresentação | `lib/src/apresentacao/` | Tradução HTTP ⇄ casos de uso | Aplicação e domínio |
| Composição | `bin/semob_etl_api.dart` | Único lugar que conhece todas as implementações e as liga | Tudo |

**Porta** é um contrato (interface) que o domínio define para falar com o mundo externo. A **infraestrutura** implementa a porta. Assim o domínio não sabe que existe MongoDB nem SendGrid, e os testes trocam as implementações reais por falsas.

---

## 3. Mapa das classes por camada

### 3.1 Domínio (`lib/src/dominio/`)

| Arquivo | O que é |
|---|---|
| `tipo_relatorio.dart` | `enum TipoRelatorio`: os tipos de relatório conhecidos |
| `detector_tipo_relatorio.dart` | `DetectorTipoRelatorio.detectar(nomeArquivo, colunas)`: descobre o tipo pelo nome do arquivo e pelas colunas |
| `sanitizador.dart` | Limpa textos vindos do HTML (espaços, caracteres estranhos) |
| `tabela_bruta.dart` | `TabelaBruta`: cabeçalhos + linhas como texto, sem interpretação |
| `leitor_de_relatorio.dart` | Porta `LeitorDeRelatorio`: `ler(bytes) → List<TabelaBruta>` |
| `transformador_de_tabela.dart` | `TransformadorDeTabela`: converte `TabelaBruta` em documentos. Tem seis conversores (um por tipo). Rejeita o arquivo se mais de **30%** das linhas forem inválidas |
| `documento_para_gravar.dart` | `DocumentoParaGravar` (`colecao`, `id`, `campos`) e `enum Colecao` (`consolidado_diario`, `operacao_linhas`) |
| `linha_rejeitada.dart` | `LinhaRejeitada`: linha descartada e o motivo |
| `situacao_viagem.dart` | Estados de uma viagem |
| `relatorio_invalido_exception.dart` | `RelatorioInvalidoException` + `enum CodigoErroRelatorio` (sem tabela, sem cabeçalhos, inconsistências acima do limite, colunas ausentes) |
| `repositorio_de_documentos.dart` | Porta `RepositorioDeDocumentos.gravar(documentos, arquivoOrigem:)` |
| `consulta_de_deltas.dart` | Porta `ConsultaDeDeltas.consultarDeltas(desdeEpochMs, limite:)` |
| `pagina_de_deltas.dart` | `PaginaDeDeltas`: resultado paginado + a lógica do **cursor** |
| Login: `erro_de_autenticacao.dart`, `lista_de_autorizados.dart`, `enviador_de_codigo.dart`, `limitador_de_tentativas.dart`, `repositorio_de_codigos_pendentes.dart` | Portas e erros do login (`ErroDeAutenticacao` com `CodigoErroAutenticacao`) |

### 3.2 Aplicação (`lib/src/aplicacao/`)

- **`ServicoDeIngestao`**: `ingerir(nomeArquivo, conteudo) → ResultadoIngestao`. Lê, transforma **todas** as tabelas e só então grava, uma vez.
- **`ResultadoIngestao` / `ResultadoDaTabela`**: resumo devolvido ao cliente (quantos documentos, rejeições, avisos).
- **`ServicoDeAutenticacao`**: `solicitarCodigo`, `enviarCodigo`, `verificarCodigo`, `verificarSessao`. Recebe as portas do domínio por construtor.
- **`EntregaDeCodigo`** (e-mail + código a enviar) e **`LimitesDeLogin`** (os quatro limitadores).
- **`TokenDeSessao`**: emite e verifica o token de sessão assinado (HMAC-SHA256).

### 3.3 Infraestrutura (`lib/src/infraestrutura/`)

| Arquivo | Implementa / faz |
|---|---|
| `leitor_html_smart_report.dart` | `LeitorDeRelatorio` com o pacote `html` |
| `repositorio_mongo.dart` | `RepositorioMongo` implementa **`RepositorioDeDocumentos` e `ConsultaDeDeltas`**. Conecta, cria índices, grava em lote e consulta deltas |
| `construtor_de_atualizacao.dart` | `montarAtualizacao` e `achatarCampos`: montam o `$set` / `$inc` do upsert (função pura, testável sem banco) |
| `normalizador_bson.dart` | `normalizarBson`: converte `Int64` do driver em `int` |
| `fernet.dart` | `decifrarFernet`, `cifrarFernet`, `gerarChaveFernet` (formato idêntico ao do Python) |
| `lista_de_autorizados_criptografada.dart` | `ListaDeAutorizados` lida do arquivo `.enc` |
| `cofre_de_autorizados.dart` | `Autorizado`, `adicionarAutorizado`, `definirAcesso`, `lerCofre`, `gravarCofre` (usado pela ferramenta de cadastro) |
| `enviador_sendgrid.dart` | `EnviadorDeCodigo` via API REST do SendGrid |
| `limitador_em_memoria.dart` | `LimitadorDeTentativas` em janela deslizante |
| `codigos_pendentes_em_memoria.dart` | `RepositorioDeCodigosPendentes` em memória |
| `leitor_de_arquivo_env.dart` | `lerArquivoEnv` / `interpretarEnv`: lê o `.env` |

### 3.4 Apresentação (`lib/src/apresentacao/`)

| Arquivo | Papel |
|---|---|
| `api.dart` | `montarApi(...)`: monta rotas + CORS + tratamento de erros |
| `configuracao.dart` | `Configuracao` e `ConfiguracaoDeLogin`: leem variáveis de ambiente |
| `cors.dart` | `middlewareDeCors` |
| `erro_de_api.dart` | `ErroDeApi`, `respostaJson`, `respostaDeErro`, middleware `tratarErros` |
| `rotas_de_sincronizacao.dart` | `GET /api/v1/sync/deltas` |
| `rotas_de_ingestao.dart` | `POST /api/v1/admin/ingest` |
| `rotas_de_autenticacao.dart` | `POST /api/v1/auth/*` |
| `exigir_sessao.dart` | Middleware `exigirSessao`: protege rotas com `Bearer` |
| `erros_de_autenticacao_http.dart` | Traduz `ErroDeAutenticacao` em status + código HTTP |
| `serializadores.dart`, `mensagens_de_erro.dart` | Conversão para JSON e textos em português |

### 3.5 Ferramentas (`tool/`)

- `autorizados.dart`: cadastra, lista, desativa e reativa e-mails; gera a chave de criptografia.
- `classificar_arquivos.dart`, `medir_leitor.dart`: apoio ao desenvolvimento.

---

## 4. Fluxo de ingestão

```mermaid
sequenceDiagram
  participant C as Cliente
  participant R as RotasDeIngestao
  participant S as ServicoDeIngestao
  participant L as LeitorDeRelatorio
  participant T as TransformadorDeTabela
  participant M as RepositorioMongo
  C->>R: POST /admin/ingest (Bearer + multipart files)
  R->>R: exigirSessao, valida tamanho e quantidade
  R->>S: ingerir(nome, bytes)
  S->>L: ler(bytes) -> tabelas
  S->>T: transformar(tipo, tabela) para cada tabela
  S->>M: gravar(documentos) uma única vez
  R-->>C: resumo por arquivo
```

Pontos importantes:
- O tamanho é recusado **pelo cabeçalho** `Content-Length`, antes de ler o corpo.
- Se **qualquer** tabela do arquivo for inválida, nada daquele arquivo é gravado.
- Tipos sem transformação geram um **aviso**, não um erro.
- Os arquivos de um mesmo envio são processados em ordem: se o segundo for recusado, o primeiro já foi gravado.

### Como o upsert funciona

Cada `DocumentoParaGravar` vira um `updateOne` com `upsert`. O `$set` usa **caminhos achatados** (`campo.subcampo`), então reingerir um relatório **atualiza** os campos sem apagar outros. Cada gravação soma 1 em `metadados.versao` e carimba `metadados.atualizado_em`, `metadados.sync_epoch_ms` e `metadados.ultimo_arquivo_origem`. Reenviar o mesmo arquivo é seguro (idempotente).

---

## 5. Fluxo de sincronização (deltas)

`GET /api/v1/sync/deltas?since_epoch_ms=<n>&limit=<1..1000>`

Resposta (campos principais): `desde_epoch_ms`, `ultimo_epoch_ms`, `tem_mais`, `consolidado_diario`, `operacao_linhas`.

**Regra do cursor** (`PaginaDeDeltas.montar`): o app guarda o `ultimo_epoch_ms` e o usa como próximo `since_epoch_ms`.
- Se a página **não está cheia**, o cursor é o maior epoch visto.
- Se está cheia (pode haver mais), o cursor é o **menor dos tetos** das coleções, para nenhuma coleção ficar com buracos.
- O repositório **completa o grupo de fronteira**: se vários documentos têm o mesmo epoch exato do último, todos entram na página. Sem isso, o próximo pedido (`> epoch`) pularia os que ficaram para trás.

---

## 6. Fluxo de login

```mermaid
sequenceDiagram
  participant U as Usuário
  participant A as API
  participant E as SendGrid
  U->>A: POST /auth/request-token {email}
  A-->>U: 200 accepted (sempre igual)
  A->>E: envia código (depois de responder)
  U->>A: POST /auth/verify-token {email, token}
  A-->>U: {session_token}
  U->>A: chamadas com Authorization: Bearer <session_token>
```

- **Código**: 8 caracteres `A-Z0-9`, gerado com `Random.secure()`, válido por 10 minutos e de **uso único**.
- **Sessão**: `base64url(email).expira_em.hmac_sha256_hex`, validade de 90 dias, sem estado no servidor. Formato **idêntico ao do Python**: um token emitido por uma API vale na outra se o segredo for o mesmo.
- **Allowlist**: arquivo cifrado (Fernet) com os e-mails permitidos. Só quem está ativo na lista entra.
- **Limites** (janela de 10 min): 3 pedidos por e-mail e 10 por IP; 5 falhas de verificação por e-mail e 20 por IP.

---

## 7. Contrato HTTP

Formato único de erro: `{"detail": {"code": "...", "message": "..."}}`. O app deve comparar pelo **`code`**, que não muda.

| Método e rota | Auth | Sucesso | Erros principais |
|---|---|---|---|
| `GET /api/v1/sync/deltas` | Não | Página de deltas | 422 `INVALID_QUERY_PARAMETER` |
| `POST /api/v1/admin/ingest` | **Bearer** | Lista de resumos | 401 `AUTH_MISSING_CREDENTIALS`, 401/403 de sessão, 503 `AUTH_NOT_CONFIGURED`, 411 `INGEST_LENGTH_REQUIRED`, 413 `INGEST_TOO_LARGE`, 422 `INGEST_NO_FILES`, 400 `INGEST_INVALID_FILE` |
| `POST /api/v1/auth/request-token` | Não | `{"status":"accepted","message":...}` | 422 `INVALID_BODY`, 429 `AUTH_TOO_MANY_ATTEMPTS` (cabeçalho `Retry-After`) |
| `POST /api/v1/auth/verify-token` | Não | `{"session_token":...}` | 401 `AUTH_CODE_INVALID`, 429, 422 |
| `POST /api/v1/auth/verify-session` | Não | `{"email":...}` | 401 `AUTH_SESSION_INVALID` / `AUTH_SESSION_EXPIRED` (com `WWW-Authenticate: Bearer`), 403 `AUTH_ACCESS_REVOKED` |

Erros inesperados viram 500 `INTERNAL_ERROR` com mensagem genérica: detalhes internos nunca vão ao cliente, só ao log.

---

## 8. Decisões de projeto e por quê

| # | Decisão | Motivo |
|---|---|---|
| 1 | **Camadas DDD com portas** | O domínio não depende de Mongo/HTTP; fica testável e substituível |
| 2 | **Fakes escritos à mão, sem mocks** | Testes mais legíveis, sem biblioteca extra, e o fake respeita o contrato da porta |
| 3 | **TDD**: teste primeiro nas regras de negócio | As regras (rejeição de 30%, cursor, limites) ficam especificadas por testes |
| 4 | **Ingestão tudo-ou-nada por arquivo** | Um relatório inválido não deixa dados pela metade |
| 5 | **Upsert com `$set` achatado + `$inc` de versão** | Reenvio idempotente e mescla campo a campo |
| 6 | **Cursor que completa o grupo de fronteira** | Evita perder documentos com o mesmo epoch entre páginas |
| 7 | **`normalizarBson`** | O driver devolve `Int64`; normalizamos na borda para o resto do código usar `int` |
| 8 | **Lógica pura separada do banco** (`montarAtualizacao`, `PaginaDeDeltas`) | Testável sem Mongo; o banco real só nos testes de integração |
| 9 | **Testes de integração com a tag `integracao`** | Rodam só quando há um Mongo disponível (`MONGO_URI`) |
| 10 | **Resposta igual para e-mail cadastrado ou não** | Impede descobrir quem tem acesso (anti-enumeração); o limite de pedidos vale para qualquer e-mail |
| 11 | **Limite verificado antes do código** | Depois de bloqueado, nem um palpite certo passa |
| 12 | **E-mail enviado depois da resposta HTTP** | O tempo de resposta não revela se o e-mail existe |
| 13 | **Sessão sem estado compatível com o Python** | Não precisa guardar sessões; migração gradual entre as duas APIs |
| 14 | **Não confiar em `X-Forwarded-For`** | Um cliente poderia forjá-lo e escapar do limite por IP |
| 15 | **Falhar fechado**: sem login configurado, a ingestão responde 503 | Nunca abrir uma rota protegida por engano |
| 16 | **API sobe mesmo sem login** | A sincronização continua funcionando; só o login fica 503 |
| 17 | **Estado do login em memória** (códigos e limites) | Basta para uma instância; o Python guardava no Mongo para várias instâncias. Reiniciar a API apaga códigos pendentes |
| 18 | **Fernet portado com `crypto` + `pointycastle`** | Reutiliza o arquivo cifrado do Python; teste compara byte a byte com a biblioteca Python |
| 19 | **`.env` + variáveis do sistema; o sistema vence** | Produção não depende de arquivo; `MONGO_URI` + `MONGO_DB` são combinados |
| 20 | **CORS sem `*`; `host` padrão `localhost`** | Menor superfície de exposição por padrão |
| 21 | **Formato de erro único e códigos estáveis** | O front depende do `code`, não do texto |
| 22 | **Segredos fora do Git** (`.env`, `segredos/`, `*.enc`) | Chaves e e-mails reais nunca devem ser versionados |

---

## 9. Configuração, execução e testes

### Variáveis de ambiente

| Variável | Uso | Padrão |
|---|---|---|
| `MONGO_URI`, `MONGO_DB` | Conexão e banco (se a URI não tiver banco, usa `MONGO_DB`) | `mongodb://localhost:27017/semob_scs` |
| `HOST`, `PORT` | Endereço da API | `localhost`, `8000` |
| `CORS_ALLOWED_ORIGINS` | Origens permitidas, separadas por vírgula (`*` é recusado) | vazio = só localhost |
| `MAX_UPLOAD_MB`, `MAX_UPLOAD_FILES` | Limites de envio | 20 e 20 |
| `SESSION_SECRET_KEY` | Assina o token de sessão | obrigatório para login |
| `ALLOWLIST_ENCRYPTION_KEY`, `ALLOWLIST_ENCRYPTED_PATH` | Chave e caminho da lista cifrada | caminho: `segredos/emails_allowlist.enc` |
| `SENDGRID_API_KEY`, `SENDGRID_FROM_EMAIL` | Envio do código (remetente **verificado** no SendGrid) | obrigatório para login |
| `ENV_FILE` | Caminho do arquivo `.env` | `.env` |

Se faltar qualquer variável do login, a API sobe com o login desligado.

### Comandos (no `cmd`, dentro da pasta do projeto)

```
dart pub get
dart test --exclude-tags integracao      # testes sem banco
dart run bin/semob_etl_api.dart          # sobe a API
dart run tool/autorizados.dart listar
dart run tool/autorizados.dart adicionar email@dominio.com "Nome" "Cargo"
dart run tool/autorizados.dart desativar email@dominio.com
```

Para os testes de integração, suba um MongoDB (por exemplo em Docker) e defina `MONGO_URI` **sem nome de banco**, como `mongodb://localhost:27018`, antes de rodar `dart test`.

### Como ler o código (ordem sugerida)

1. `dominio/tabela_bruta.dart` e `dominio/transformador_de_tabela.dart`: o coração das regras.
2. `aplicacao/servico_de_ingestao.dart`: como as peças se encadeiam.
3. `apresentacao/api.dart`: como as rotas se ligam.
4. `bin/semob_etl_api.dart`: como tudo é montado.
5. Os testes em `test/`: cada arquivo mostra o comportamento esperado de uma classe.

---

## 10. Pendências e limitações conhecidas

- **WebSocket `/ws/sync`**, **rotas de análise** e **pasta monitorada (hot folder)** ainda não portados.
- **Estado do login em memória**: serve a uma instância; para várias instâncias seria preciso guardar códigos e limites no Mongo.
- **Ingestão por vários arquivos não é atômica entre arquivos** (só dentro de cada arquivo).
- **Remetente de e-mail pessoal** serve para desenvolvimento; em produção, usar um domínio da organização autenticado no SendGrid.
- **Dados reais** (relatórios da prefeitura em `test/fixtures/`): decidir se entram no repositório ou se são trocados por exemplos fictícios.
- Possível uso de `Isolate.run` na leitura de relatórios grandes, dependendo do tempo medido (`tool/medir_leitor.dart`).

---

## 11. Fontes

- Dart: [Effective Dart](https://dart.dev/effective-dart), [records e patterns](https://dart.dev/language/records), [class modifiers](https://dart.dev/language/class-modifiers)
- [`shelf`](https://pub.dev/packages/shelf) e [`shelf_router`](https://pub.dev/packages/shelf_router)
- [`mongo_dart`](https://pub.dev/packages/mongo_dart)
- Especificação do [Fernet](https://github.com/fernet/spec/blob/master/Spec.md)
- [SendGrid — Mail Send API (v3)](https://www.twilio.com/docs/sendgrid/api-reference/mail-send/mail-send)
- Código de referência: API original em Python (`semob_etl_api`), usada como especificação do comportamento
