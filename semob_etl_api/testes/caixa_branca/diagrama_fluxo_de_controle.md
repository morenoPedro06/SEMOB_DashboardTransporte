graph TD
    %% Definição de Estilos
    classDef start_end fill:#2d3436,stroke:#dfe6e9,stroke-width:2px,color:#fff,shape:circle;
    classDef process fill:#0984e3,stroke:#74b9ff,stroke-width:2px,color:#fff;
    classDef decision fill:#e84393,stroke:#fd79a8,stroke-width:2px,color:#fff,shape:diamond;
    classDef error fill:#d63031,stroke:#ff7675,stroke-width:2px,color:#fff;
    classDef success fill:#00b894,stroke:#55efc4,stroke-width:2px,color:#fff;

    %% Nós
    Start((Início)):::start_end
    Parse[Extrair Linhas do Arquivo]:::process
    CondEmpty{Linhas == 0?}:::decision
    ErrEmpty((Erro: Arquivo Vazio)):::error
    
    Detect[Detectar Tipo por Cabeçalho]:::process
    CondType{Qual o Tipo?}:::decision
    
    ProcGeral[_process_resumo_geral]:::process
    ProcFCV[_process_fcv]:::process
    ProcPass[_process_passageiros]:::process
    ProcFxResumo[_process_resumo_faixa_horaria]:::process
    ProcFxLinhas[_process_partidas_por_linha]:::process
    ProcResumoLinhas[_process_resumo_linhas]:::process
    
    ErrType((Erro: Desconhecido)):::error
    
    SetColGeral[Coleção: consolidado_diario]:::process
    SetColLinhas[Coleção: operacao_linhas]:::process
    
    EndSucesso((Sucesso: Docs Retornados)):::success

    %% Arestas / Fluxo de Controle
    Start --> Parse
    Parse --> CondEmpty
    CondEmpty -- "Sim (True)" --> ErrEmpty
    CondEmpty -- "Não (False)" --> Detect
    
    Detect --> CondType
    
    CondType -- "RESUMO_GERAL" --> ProcGeral
    CondType -- "FCV" --> ProcFCV
    CondType -- "PASSAGEIROS" --> ProcPass
    CondType -- "FAIXA_HORARIA_RESUMO" --> ProcFxResumo
    
    CondType -- "FAIXA_HORARIA_LINHAS" --> ProcFxLinhas
    CondType -- "RESUMO_LINHAS" --> ProcResumoLinhas
    
    CondType -- "DESCONHECIDO" --> ErrType
    
    ProcGeral --> SetColGeral
    ProcFCV --> SetColGeral
    ProcPass --> SetColGeral
    ProcFxResumo --> SetColGeral
    
    ProcFxLinhas --> SetColLinhas
    ProcResumoLinhas --> SetColLinhas
    
    SetColGeral --> EndSucesso
    SetColLinhas --> EndSucesso