```mermaid
flowchart LR
  subgraph Intranet["Rede Interna Privada CMOB / Prefeitura de São Caetano do Sul (Intranet / VPN)<br/>[RF26: Uso Estritamente Interno | RNF03: 100% Autenticado | RNF06: Sem Exposição Pública]"]
    direction LR

    subgraph ClientTier["1. Camada de Nós Clientes (Dispositivos)"]
      direction TB
      TV["<b>&lt;&lt;device&gt;&gt; Parede de Monitores CMOB</b><br/><i>&lt;&lt;executionEnvironment&gt;&gt; Browser Kiosk</i><br/>📦 semob_dashboard_web.wasm (Flutter Web)<br/>[RNF02: Leitura ≤ 5s | RF04, RF05, RF06, RF23]"]
      
      WS["<b>&lt;&lt;device&gt;&gt; Estação Analista / Admin CMOB</b><br/><i>&lt;&lt;executionEnvironment&gt;&gt; Browser Desktop</i><br/>📦 semob_dashboard_web.wasm<br/>📄 Planilhas_GPS_Catraca_D1.xlsx/.csv (RF01, RF02, RNF05)<br/>📄 Relatorios_Prestacao_Contas.csv/.xlsx (RF15, RF16, RF17)"]
      
      MOB["<b>&lt;&lt;device&gt;&gt; Dispositivo Móvel Institucional</b><br/><i>&lt;&lt;executionEnvironment&gt;&gt; Android / iOS / PWA</i><br/>📦 semob_mobile_app (Flutter Mobile)<br/>[RF24: Dashboard Mobile | RF25: Ocorrências]"]
    end

    subgraph AppTier["2. Camada de Aplicação & Cache"]
      direction TB
      subgraph AppServer["<b>&lt;&lt;server&gt;&gt; Servidor de Aplicação SEMOB (Docker / Linux)</b>"]
        AUTH["⚙️ <b>API Gateway & Auth Guard</b><br/>Login Institucional & Gestão CMOB<br/>[RF20, RF21, RNF03]"]
        INGEST["⚙️ <b>Serviço de Ingestão & Parser D+1</b><br/>Preserva Cabeçalho & Trata Falha GPS<br/>[RF01, RF02, RNF04, RNF05]"]
        QUERY["⚙️ <b>Motor de Consultas, Alertas & Exportação</b><br/>Alerta Crédito Circulante & Geração CSV<br/>[RF03, RF07..RF17, RF19]"]
      end

      CACHE["<b>&lt;&lt;executionEnvironment&gt;&gt; Serviço de Cache em Memória</b><br/>⚡ kpi_painel_resumo_cache<br/>Pré-cálculo RF04, RF05, RF06<br/>[RF29 | RNF01: Tempo de Resposta ≤ 3s]"]
    end

    subgraph DataTier["3. Camada de Persistência NoSQL (RNF09)"]
      direction TB
      subgraph NoSQL["<b>&lt;&lt;databaseServer&gt;&gt; Servidor NoSQL Orientado a Documentos (MongoDB)</b>"]
        AGG["🔄 <b>Engine de Pipelines de Agregação</b><br/>Somas, Médias, Filtro Sáb/Dom e Granularidade<br/>[RF08, RF10, RF28]"]
        
        subgraph Collections["<b>Coleções de Série Temporal & Agregados de Domínio [RF27, RNF08, RNF10]</b>"]
          C1[("🗄️ <b>viagens_diarias_por_linha</b><br/>Time-Series: 10 Linhas, KM, Atrasos, Flag GPS<br/>[RF01, RF03, RF19, RNF04]")]
          C2[("🗄️ <b>catraca_diaria</b><br/>Time-Series: Pagantes, Antecipados VT, Gratuidade 50+<br/>[RF02, RF07, RF08]")]
          C3[("🗄️ <b>credito_sistema</b><br/>Aggregate: Venda Antecipada vs. Uso e Saldo<br/>[RF09, RF13, RF14]")]
          C4[("🗄️ <b>frota_e_usuarios</b><br/>Aggregate: Ativos/Manut/Reserva e Contas CMOB<br/>[RF18, RF20, RF21]")]
        end
      end
    end

    %% Comunicações entre Nós Clientes e Aplicação
    TV -- "HTTPS / REST (JSON + JWT)" --> AUTH
    WS -- "HTTPS / Multipart Upload (.xlsx / .csv D+1)" --> AUTH
    MOB -- "HTTPS / REST (JSON + JWT)" --> AUTH

    AUTH --> INGEST
    AUTH --> QUERY

    %% Comunicações Internas de Aplicação, Cache e Banco NoSQL
    QUERY <-->|"Leitura Rápida ≤ 3s (RF29 / RNF01)"| CACHE
    INGEST -->|"Persiste Agregados (RF27 / RNF04)"| Collections
    INGEST -.->|"Invalida/Atualiza Cache após Importação D+1"| CACHE
    QUERY -->|"Executa Agregações (RF28)"| AGG
    AGG -->|"Lê Séries Temporais (RNF10)"| Collections
  end

  %% Estilização Institucional Azul Flat (RF23)
  classDef boundary fill:#0B192C,stroke:#F87171,stroke-width:2px,stroke-dasharray: 5 5,color:#F8FAFC;
  classDef tier fill:#0F223D,stroke:#264673,stroke-width:1px,color:#94A3B8;
  classDef nodeBox fill:#132743,stroke:#38BDF8,stroke-width:1.5px,color:#F8FAFC;
  classDef cacheBox fill:#132743,stroke:#34D399,stroke-width:1.5px,color:#F8FAFC;
  classDef dbBox fill:#132743,stroke:#A78BFA,stroke-width:1.5px,color:#F8FAFC;

  class Intranet boundary;
  class ClientTier,AppTier,DataTier tier;
  class TV,WS,MOB,AppServer,AUTH,INGEST,QUERY nodeBox;
  class CACHE cacheBox;
  class NoSQL,AGG,Collections,C1,C2,C3,C4 dbBox;
```
