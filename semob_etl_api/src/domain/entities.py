from enum import Enum
from typing import Dict, Any, List, Optional
from pydantic import BaseModel, Field


class ReportType(str, Enum):
    """
    Enumeração de Domínio que classifica todos os tipos de relatórios
    operacionais utilizados pela SEMOB de São Caetano do Sul.
    """
    RESUMO_GERAL = "RESUMO_GERAL"           # Ex: Quinzenal_202609, Mensal_202607
    FCV = "FCV"                             # Ex: Quinzenal_FCV_202609 (Fator Cumprimento Viagem)
    PASSAGEIROS = "PASSAGEIROS"             # Ex: Passageiros_Quinzenal
    RESUMO_FAIXA_HORARIA = "RESUMO_FX_HR"   # Ex: Quinzenal_Resumo_FxHr_202609
    RESUMO_LINHAS = "RESUMO_LINHAS"         # Ex: Quinzenal_Linhas_202609
    PARTIDAS_FAIXA_HORARIA = "PARTIDAS_FX"  # Ex: Quinzenal_FxHr_202609


class ReportDetector:
    """
    Serviço de Domínio responsável por inspecionar o nome do arquivo ou as colunas (headers)
    de uma tabela (seja ela vinda de HTML, CSV ou JSON) e descobrir automaticamente
    a qual tipo de relatório aqueles dados pertencem.
    """

    @staticmethod
    def detect(filename: str, sample_headers: List[str]) -> ReportType:
        name_upper = filename.upper()
        headers_set = {h.strip() for h in sample_headers}

        # 1. Detecção prioritária pelas colunas da tabela (Ideal para CSV/JSON genéricos)
        if {"manha_p", "manha_r", "tarde_p", "noite_p"}.issubset(headers_set):
            return ReportType.FCV
        if {"Catraca", "Antecipados", "Não Pagantes"}.issubset(headers_set):
            return ReportType.PASSAGEIROS
        if {"kmProd", "kmImprod", "nrViagensProgr"}.issubset(headers_set):
            return ReportType.RESUMO_GERAL
        if {"Linha", "Fx_Hor", "Partidas"}.issubset(headers_set):
            return ReportType.PARTIDAS_FAIXA_HORARIA
        if {"Linha", "kmTotal", "nrViagens"}.issubset(headers_set):
            return ReportType.RESUMO_LINHAS
        if {"Fx_Hor", "Nr_Veiculos", "Nr_Viagens"}.issubset(headers_set) and "Linha" not in headers_set:
            return ReportType.RESUMO_FAIXA_HORARIA

        # 2. Fallback pelo padrão de nomenclatura do arquivo (Smart Report)
        if "_FCV_" in name_upper:
            return ReportType.FCV
        if "PASSAGEIROS" in name_upper:
            return ReportType.PASSAGEIROS
        if "_RESUMO_FXHR_" in name_upper:
            return ReportType.RESUMO_FAIXA_HORARIA
        if "_LINHAS_" in name_upper:
            return ReportType.RESUMO_LINHAS
        if "_FXHR_" in name_upper:
            return ReportType.PARTIDAS_FAIXA_HORARIA

        return ReportType.RESUMO_GERAL


class IngestionResult(BaseModel):
    """Objeto de Valor (Value Object) que resume o resultado de uma operação de ETL."""
    filename: str
    report_type: ReportType
    target_collection: str
    records_processed: int
    records_upserted: int
    exported_json_path: Optional[str] = None
    exported_csv_path: Optional[str] = None