from datetime import datetime, timezone
from typing import List, Dict, Any, Optional
from pymongo import MongoClient, UpdateOne
from pymongo.database import Database
from pymongo.collection import Collection


class SemobMongoRepository:
    """
    Camada de Infraestrutura (DDD Repository):
    Gerencia uma ÚNICA conexão (Connection Pool Singleton) com o cluster MongoDB
    ('semob-scs-prod' ou local) e centraliza todas as escritas (Bulk Upsert)
    e consultas analíticas (Aggregation Pipelines) para o Dashboard.
    """
    _instance: Optional["SemobMongoRepository"] = None
    _client: Optional[MongoClient] = None

    def __new__(cls, uri: str = "mongodb://localhost:27017/", db_name: str = "semob_scs"):
        if cls._instance is None:
            cls._instance = super().__new__(cls)
            cls._client = MongoClient(uri, maxPoolSize=50, serverSelectionTimeoutMS=5000)
            cls._instance.db_name = db_name
        return cls._instance

    @property
    def db(self) -> Database:
        if self._client is None:
            raise ConnectionError("Cliente MongoDB não inicializado.")
        return self._client[self.db_name]

    @property
    def consolidado_diario(self) -> Collection:
        """Coleção 1: Dados diários unificados do sistema (Resumo, FCV, Passageiros)."""
        return self.db["consolidado_diario"]

    @property
    def operacao_linhas(self) -> Collection:
        """Coleção 2: Dados diários por linha e faixa horária (KM, Viagens e Partidas)."""
        return self.db["operacao_linhas"]

    def ensure_indexes(self) -> None:
        """
        Cria os índices nas coleções para garantir que os filtros de período e linha
        no dashboard respondam em poucos milissegundos.
        """
        self.consolidado_diario.create_index([("data", 1)])
        self.operacao_linhas.create_index([("linha", 1), ("data", 1)])

    def bulk_upsert(self, collection_name: str, documents: List[Dict[str, Any]]) -> int:
        """
        Executa um lote de atualizações/inserções (Upsert) em uma única viagem de rede.
        Como usamos '$set' com dot-notation nos campos, enviar um relatório de FCV
        apenas adiciona o bloco 'viagens.fcv_periodos' ao documento daquele dia,
        sem apagar os dados de 'passageiros' ou 'quilometragem' que já estavam lá!
        """
        if not documents:
            return 0

        target_collection = self.db[collection_name]
        now_iso = datetime.now(timezone.utc).isoformat()

        operations = []
        for doc in documents:
            doc_id = doc["_id"]
            fields_to_set = {k: v for k, v in doc.items() if k != "_id"}
            fields_to_set["metadados.atualizado_em"] = now_iso

            operations.append(
                UpdateOne(
                    {"_id": doc_id},
                    {"$set": fields_to_set},
                    upsert=True
                )
            )

        result = target_collection.bulk_write(operations, ordered=False)
        return result.upserted_count + result.modified_count

    # =========================================================================
    # QUERIES E AGGREGATION PIPELINES PARA O DASHBOARD (COMENTADAS)
    # =========================================================================

    def query_kpis_periodo(self, data_inicio: str, data_fim: str) -> Dict[str, Any]:
        """
        QUERY 1: Indicadores Globais (Cards do Topo do Dashboard).
        Calcula o total de passageiros, KM produtivo vs. improdutivo e o Índice de
        Cumprimento de Viagens (FCV %) em um intervalo de datas.
        """
        pipeline = [
            # Estágio 1 ($match): Filtra apenas os dias dentro do período selecionado no Dashboard
            {
                "$match": {
                    "data": {"$gte": data_inicio, "$lte": data_fim}
                }
            },
            # Estágio 2 ($group): Soma todas as métricas do período em um único resultado
            {
                "$group": {
                    "_id": None,
                    "dias_contabilizados": {"$sum": 1},
                    "total_passageiros": {"$sum": "$passageiros.total"},
                    "passageiros_pagantes_catraca": {"$sum": "$passageiros.catraca"},
                    "passageiros_antecipados": {"$sum": "$passageiros.antecipados"},
                    "passageiros_gratuidades": {"$sum": "$passageiros.nao_pagantes"},
                    "viagens_programadas": {"$sum": "$viagens.programadas"},
                    "viagens_realizadas": {"$sum": "$viagens.realizadas"},
                    "km_produtivo": {"$sum": "$quilometragem.produtiva"},
                    "km_improdutivo": {"$sum": "$quilometragem.improdutiva"},
                    "km_total": {"$sum": "$quilometragem.total"}
                }
            },
            # Estágio 3 ($project): Calcula os percentuais (FCV % e Taxa de KM Improdutivo %)
            {
                "$project": {
                    "_id": 0,
                    "dias_contabilizados": 1,
                    "total_passageiros": 1,
                    "passageiros_pagantes_catraca": 1,
                    "passageiros_antecipados": 1,
                    "passageiros_gratuidades": 1,
                    "viagens_programadas": 1,
                    "viagens_realizadas": 1,
                    "km_produtivo": {"$round": ["$km_produtivo", 2]},
                    "km_improdutivo": {"$round": ["$km_improdutivo", 2]},
                    "km_total": {"$round": ["$km_total", 2]},
                    "fcv_percentual": {
                        "$cond": [
                            {"$gt": ["$viagens_programadas", 0]},
                            {
                                "$round": [
                                    {"$multiply": [{"$divide": ["$viagens_realizadas", "$viagens_programadas"]}, 100]},
                                    2
                                ]
                            },
                            0.0
                        ]
                    },
                    "percentual_km_improdutivo": {
                        "$cond": [
                            {"$gt": ["$km_total", 0]},
                            {
                                "$round": [
                                    {"$multiply": [{"$divide": ["$km_improdutivo", "$km_total"]}, 100]},
                                    2
                                ]
                            },
                            0.0
                        ]
                    }
                }
            }
        ]
        results = list(self.consolidado_diario.aggregate(pipeline))
        return results[0] if results else {}

    def query_ranking_linhas(self, data_inicio: str, data_fim: str) -> List[Dict[str, Any]]:
        """
        QUERY 2: Ranking de Operação por Linha (Gráfico de Barras / Tabela de Linhas).
        Agrupa os dados da coleção 'operacao_linhas' por número da linha e ordena
        da linha com maior quilometragem/viagens para a menor.
        """
        pipeline = [
            # Estágio 1 ($match): Filtra pelo intervalo de datas
            {
                "$match": {
                    "data": {"$gte": data_inicio, "$lte": data_fim}
                }
            },
            # Estágio 2 ($group): Agrupa pelo código da linha ('01', '02', ..., '11')
            {
                "$group": {
                    "_id": "$linha",
                    "km_acumulado": {"$sum": "$km_total"},
                    "viagens_acumuladas": {"$sum": "$viagens_total"},
                    "dias_operados": {"$sum": 1}
                }
            },
            # Estágio 3 ($project): Formata a saída e calcula a média diária de KM da linha
            {
                "$project": {
                    "_id": 0,
                    "linha": "$_id",
                    "km_acumulado": {"$round": ["$km_acumulado", 2]},
                    "viagens_acumuladas": 1,
                    "dias_operados": 1,
                    "media_km_diario": {
                        "$round": [{"$divide": ["$km_acumulado", "$dias_operados"]}, 2]
                    }
                }
            },
            # Estágio 4 ($sort): Ordena da linha que mais rodou KM para a que menos rodou
            {"$sort": {"km_acumulado": -1}}
        ]
        return list(self.operacao_linhas.aggregate(pipeline))

    def query_distribuicao_horaria_linha(self, data_iso: str, linha: str) -> List[Dict[str, Any]]:
        """
        QUERY 3: Curva de Oferta Horária e Headway (Gráfico de Linha por Faixa Horária).
        Desempacota ($unwind) o array 'faixas_horarias' de uma linha em um dia específico
        para exibir quantos ônibus rodaram e em quais minutos saíram em cada hora do dia.
        """
        linha_formatada = linha.strip().zfill(2)
        pipeline = [
            # Estágio 1 ($match): Busca exatamente o documento do dia e linha desejados
            {
                "$match": {
                    "_id": f"{data_iso}_L{linha_formatada}"
                }
            },
            # Estágio 2 ($unwind): Transforma cada item do array 'faixas_horarias' em uma linha
            {"$unwind": "$faixas_horarias"},
            # Estágio 3 ($sort): Garante a ordem cronológica das 4h até as 23h/0h
            {"$sort": {"faixas_horarias.hora": 1}},
            # Estágio 4 ($project): Retorna a estrutura limpa pronta para o gráfico no Flutter
            {
                "$project": {
                    "_id": 0,
                    "hora": "$faixas_horarias.hora",
                    "faixa_label": "$faixas_horarias.faixa_label",
                    "veiculos": "$faixas_horarias.veiculos",
                    "viagens": "$faixas_horarias.viagens",
                    "partidas_minutos": "$faixas_horarias.partidas_minutos"
                }
            }
        ]
        return list(self.operacao_linhas.aggregate(pipeline))