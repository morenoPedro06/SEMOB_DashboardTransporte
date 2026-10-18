from typing import List, Dict, Any
from pathlib import Path

# Importamos as regras de negócio e ferramentas limpas do nosso Domínio
from src.domain.sanitizers import DataSanitizer
from src.domain.entities import TipoRelatorio, DetectorRelatorio
from src.infrastructure.parsers import SmartReportParser

class ETLService:
    """
    Camada de Aplicação (Orquestração).
    Recebe um arquivo, pede para a Infraestrutura extrair as linhas (HTML/CSV/JSON),
    pede para o Domínio identificar o tipo de relatório, e formata os documentos 
    para serem inseridos no MongoDB.
    """
    
    def __init__(self, parser: SmartReportParser):
        self.parser = parser

    def process_file(self, file_path: Path) -> Dict[str, Any]:
        """Processa um arquivo físico e devolve os documentos e a coleção de destino."""
        rows = self.parser.extract_table_rows(file_path)
        
        if not rows:
            return {"status": "error", "message": "Arquivo vazio ou não legível", "docs": [], "collection": None}

        # Identifica o tipo do relatório pelos cabeçalhos da primeira linha
        cabecalhos = list(rows[0].keys())
        tipo = DetectorRelatorio.identificar_por_cabecalho(cabecalhos)

        docs = []
        colecao_destino = "consolidado_diario" # Coleção padrão

        # Roteamento baseado no tipo detectado
        if tipo == TipoRelatorio.RESUMO_GERAL:
            docs = self._process_resumo_geral(rows)
            
        elif tipo == TipoRelatorio.FCV:
            docs = self._process_fcv(rows)
            
        elif tipo == TipoRelatorio.PASSAGEIROS:
            docs = self._process_passageiros(rows)
            
        elif tipo == TipoRelatorio.FAIXA_HORARIA_RESUMO:
            docs = self._process_resumo_faixa_horaria(rows)
            
        elif tipo == TipoRelatorio.RESUMO_LINHAS:
            docs = self._process_resumo_linhas(rows)
            colecao_destino = "operacao_linhas"
            
        elif tipo == TipoRelatorio.FAIXA_HORARIA_LINHAS:
            docs = self._process_partidas_por_linha(rows)
            colecao_destino = "operacao_linhas"
            
        else:
            return {"status": "error", "message": "Tipo de relatório desconhecido", "docs": [], "collection": None}

        return {
            "status": "success",
            "tipo": tipo.value,
            "collection": colecao_destino,
            "docs": docs
        }

    # =========================================================================
    # FUNÇÕES PRIVADAS DE TRANSFORMAÇÃO DE CADA RELATÓRIO
    # Nota: Usamos "ponto" (dot notation) nas chaves como "frota.veiculos_total".
    # Isso instrui o MongoDB a fazer um MERGE (atualizar só esse campo) em vez 
    # de apagar o objeto inteiro quando o MongoRepository fizer o Upsert com $set.
    # =========================================================================

    def _process_resumo_geral(self, rows: List[Dict[str, str]]) -> List[Dict[str, Any]]:
        docs = []
        for row in rows:
            iso_date = DataSanitizer.parse_date_br(row.get("Data", ""))
            if not iso_date:
                continue # Pula linhas como "Total Geral"

            docs.append({
                "_id": iso_date,
                "data": iso_date,
                "dia_semana": row.get("diaSem", ""),
                "frota.veiculos_total": DataSanitizer.clean_int(row.get("nrVeiculos", "0")),
                "frota.max_veiculos_faixa": DataSanitizer.clean_int(row.get("nrMaxVeicFx", "0")),
                "viagens.programadas": DataSanitizer.clean_int(row.get("nrViagensProgr", "0")),
                "viagens.realizadas": DataSanitizer.clean_int(row.get("nrViagensRealiz", "0")),
                "viagens.diferenca": DataSanitizer.clean_int(row.get("Dif Viagens", "0")),
                "quilometragem.produtiva": DataSanitizer.clean_float(row.get("kmProd", "0")),
                "quilometragem.improdutiva": DataSanitizer.clean_float(row.get("kmImprod", "0")),
                "quilometragem.total": DataSanitizer.clean_float(row.get("kmTotal", "0"))
            })
        return docs

    def _process_fcv(self, rows: List[Dict[str, str]]) -> List[Dict[str, Any]]:
        docs = []
        for row in rows:
            iso_date = DataSanitizer.parse_date_br(row.get("Data", ""))
            if not iso_date:
                continue

            docs.append({
                "_id": iso_date,
                "data": iso_date,
                "viagens.fcv_periodos.manha.programadas": DataSanitizer.clean_int(row.get("manha_p", "0")),
                "viagens.fcv_periodos.manha.realizadas": DataSanitizer.clean_int(row.get("manha_r", "0")),
                "viagens.fcv_periodos.tarde.programadas": DataSanitizer.clean_int(row.get("tarde_p", "0")),
                "viagens.fcv_periodos.tarde.realizadas": DataSanitizer.clean_int(row.get("tarde_r", "0")),
                "viagens.fcv_periodos.noite.programadas": DataSanitizer.clean_int(row.get("noite_p", "0")),
                "viagens.fcv_periodos.noite.realizadas": DataSanitizer.clean_int(row.get("noite_r", "0"))
            })
        return docs

    def _process_passageiros(self, rows: List[Dict[str, str]]) -> List[Dict[str, Any]]:
        docs = []
        for row in rows:
            mes = row.get("Mês", "").strip()
            dia = row.get("Dia", "").strip()
            if not dia.isdigit():
                continue # Pula "Total Mês"

            iso_date = f"{mes}-{dia.zfill(2)}"
            docs.append({
                "_id": iso_date,
                "data": iso_date,
                "passageiros.catraca": DataSanitizer.clean_int(row.get("Catraca", "0")),
                "passageiros.antecipados": DataSanitizer.clean_int(row.get("Antecipados", "0")),
                "passageiros.nao_pagantes": DataSanitizer.clean_int(row.get("Não Pagantes", "0")),
                "passageiros.total": DataSanitizer.clean_int(row.get("Total Passageiros", "0"))
            })
        return docs

    def _process_resumo_faixa_horaria(self, rows: List[Dict[str, str]]) -> List[Dict[str, Any]]:
        grouped = {}
        for row in rows:
            iso_date = DataSanitizer.parse_date_br(row.get("Data", ""))
            if not iso_date:
                continue

            if iso_date not in grouped:
                grouped[iso_date] = []

            grouped[iso_date].append({
                "hora": DataSanitizer.parse_hour_band(row.get("Fx_Hor", "")),
                "faixa_label": row.get("Fx_Hor", ""),
                "veiculos": DataSanitizer.clean_int(row.get("Nr_Veiculos", "0")),
                "viagens": DataSanitizer.clean_int(row.get("Nr_Viagens", "0"))
            })

        return [
            {
                "_id": date_key,
                "data": date_key,
                "resumo_faixas_horarias": faixas
            }
            for date_key, faixas in grouped.items()
        ]

    def _process_resumo_linhas(self, rows: List[Dict[str, str]]) -> List[Dict[str, Any]]:
        docs = []
        for row in rows:
            iso_date = DataSanitizer.parse_date_br(row.get("Data", ""))
            linha = row.get("Linha", "").strip().zfill(2)
            if not iso_date or not linha:
                continue

            docs.append({
                "_id": f"{iso_date}_L{linha}",
                "data": iso_date,
                "linha": linha,
                "km_total": DataSanitizer.clean_float(row.get("kmTotal", "0")),
                "viagens_total": DataSanitizer.clean_int(row.get("nrViagens", "0"))
            })
        return docs

    def _process_partidas_por_linha(self, rows: List[Dict[str, str]]) -> List[Dict[str, Any]]:
        grouped = {}
        for row in rows:
            iso_date = DataSanitizer.parse_date_br(row.get("Data", ""))
            linha = row.get("Linha", "").strip().zfill(2)
            if not iso_date or not linha:
                continue

            doc_id = f"{iso_date}_L{linha}"
            if doc_id not in grouped:
                grouped[doc_id] = {
                    "_id": doc_id,
                    "data": iso_date,
                    "linha": linha,
                    "faixas_horarias": []
                }

            grouped[doc_id]["faixas_horarias"].append({
                "hora": DataSanitizer.parse_hour_band(row.get("Fx_Hor", "")),
                "faixa_label": row.get("Fx_Hor", ""),
                "veiculos": DataSanitizer.clean_int(row.get("Nr_Veiculos", "0")),
                "viagens": DataSanitizer.clean_int(row.get("Nr_Viagens", "0")),
                "partidas_minutos": DataSanitizer.parse_departures(row.get("Partidas", ""))
            })

        return list(grouped.values())