import re
from datetime import datetime
from typing import List, Optional


class DataSanitizer:
    """
    Camada de Domínio: Responsável exclusivamente pelas regras de limpeza,
    normalização e conversão de tipos de dados brutos oriundos dos relatórios legados
    (Smart Report HTML) ou de planilhas CSV/JSON enviadas pelo painel Admin.
    """

    @staticmethod
    def clean_float(value: Optional[str | float | int]) -> float:
        """
        Converte valores numéricos formatados no padrão brasileiro ('1.803,2' ou '1803,2')
        ou números nativos (de um JSON) para float do Python (1803.2).
        """
        if value is None:
            return 0.0
        if isinstance(value, (float, int)):
            return float(value)

        cleaned = str(value).strip()
        if not cleaned:
            return 0.0

        # Se houver vírgula, assumimos formatação BR (ponto = milhar, vírgula = decimal)
        if "," in cleaned:
            cleaned = cleaned.replace(".", "").replace(",", ".")

        try:
            return float(cleaned)
        except ValueError:
            return 0.0

    @staticmethod
    def clean_int(value: Optional[str | int | float]) -> int:
        """
        Converte strings com separador de milhar ('32.343' ou '   7.701')
        ou inteiros nativos para int do Python (32343).
        """
        if value is None:
            return 0
        if isinstance(value, int):
            return value
        if isinstance(value, float):
            return int(value)

        cleaned = str(value).strip().replace(".", "")
        if not cleaned:
            return 0

        try:
            return int(cleaned)
        except ValueError:
            return 0

    @staticmethod
    def parse_date_to_iso(date_str: Optional[str]) -> Optional[str]:
        """
        Converte datas no formato brasileiro ('01/09/2026') ou já em ISO ('2026-09-01')
        para o padrão ISO-8601 ('YYYY-MM-DD').
        Retorna None quando encontra linhas de rodapé como 'Total Geral', 'Total Mês' ou vazio.
        """
        if not date_str:
            return None

        cleaned = str(date_str).strip()

        # Caso 1: Formato Brasileiro DD/MM/YYYY (Padrão do Smart Report)
        if re.match(r"^\d{2}/\d{2}/\d{4}$", cleaned):
            dt = datetime.strptime(cleaned, "%d/%m/%Y")
            return dt.strftime("%Y-%m-%d")

        # Caso 2: Formato ISO YYYY-MM-DD (Caso venha de um CSV ou JSON já tratado)
        if re.match(r"^\d{4}-\d{2}-\d{2}$", cleaned):
            return cleaned

        return None

    @staticmethod
    def parse_hour_band(fx_str: Optional[str | int]) -> int:
        """
        Extrai o número inteiro da faixa horária (ex: '4hs' -> 4, '12hs' -> 12, '0hs' -> 0).
        """
        if fx_str is None:
            return 0
        if isinstance(fx_str, int):
            return fx_str

        digits = re.sub(r"\D", "", str(fx_str))
        return int(digits) if digits else 0

    @staticmethod
    def parse_departures(partidas_val: Optional[str | List[int]]) -> List[int]:
        """
        Converte a string de partidas do Smart Report ('35 > 55 > 56')
        ou uma lista vinda de um JSON em uma lista de inteiros [35, 55, 56].
        """
        if not partidas_val:
            return []
        if isinstance(partidas_val, list):
            return [int(x) for x in partidas_val if str(x).strip().isdigit()]

        parts = str(partidas_val).split(">")
        return [int(p.strip()) for p in parts if p.strip().isdigit()]