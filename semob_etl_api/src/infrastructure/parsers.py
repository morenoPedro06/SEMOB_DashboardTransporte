import csv
import json
from pathlib import Path
from typing import List, Dict
from bs4 import BeautifulSoup

class SmartReportParser:
    """
    Analisador polimórfico (Facade/Strategy) para extrair dados tabulares.
    Suporta arquivos HTML legados (Cp1252 da SEMOB), planilhas CSV e JSON.
    """
    def __init__(self, encoding: str = "cp1252"):
        # cp1252 é o encoding padrão do Windows para manter acentos (ex: 'Mês', 'Não Pagantes')
        self.encoding = encoding

    def extract_table_rows(self, file_path: Path) -> List[Dict[str, str]]:
        """
        Descobre a extensão do arquivo e direciona para o parser correto.
        Retorna sempre uma lista de dicionários padronizada.
        """
        if not file_path.exists():
            raise FileNotFoundError(f"Arquivo não encontrado: {file_path}")

        suffix = file_path.suffix.lower()

        if suffix == ".html":
            return self._parse_html(file_path)
        elif suffix == ".csv":
            return self._parse_csv(file_path)
        elif suffix == ".json":
            return self._parse_json(file_path)
        else:
            raise ValueError(f"Formato de arquivo não suportado: {suffix}")

    # =========================================================================
    # ESTRATÉGIAS DE PARSING INTERNAS (Encapsuladas)
    # =========================================================================

    def _parse_html(self, file_path: Path) -> List[Dict[str, str]]:
        """
        Faz a leitura do HTML gerado pelo Smart Report da SEMOB,
        procurando a última 'table' com a classe 'data'.
        """
        with open(file_path, "r", encoding=self.encoding, errors="replace") as f:
            content = f.read()

        soup = BeautifulSoup(content, "html.parser")
        data_tables = soup.find_all("table", class_="data")
        
        if not data_tables:
            return []
            
        # O sistema gera duas tabelas (cabeçalho da empresa e dados). Pegamos a última.
        target_table = data_tables[-1]
        
        # Extrai os nomes das colunas (<th>)
        headers = [th.get_text(strip=True) for th in target_table.find_all("th")]
        
        rows = []
        for tr in target_table.find_all("tr"):
            # Extrai os dados das células (<td>)
            cells = [td.get_text(strip=True) for td in tr.find_all("td")]
            
            # Ignora linhas vazias ou de cabeçalho que não batem com o número de colunas
            if not cells or len(cells) != len(headers):
                continue
                
            # Cria um dicionário { "Nome da Coluna": "Valor" } para a linha
            rows.append(dict(zip(headers, cells)))
            
        return rows

    def _parse_csv(self, file_path: Path) -> List[Dict[str, str]]:
        """
        Faz a leitura de arquivos CSV, detectando automaticamente 
        se o separador é vírgula (,) ou ponto e vírgula (;).
        """
        with open(file_path, "r", encoding="utf-8", errors="replace") as f:
            sample = f.read(2048)
            f.seek(0)
            
            try:
                # Tenta adivinhar qual é o separador do CSV (muito útil se usuários subirem do Excel)
                dialect = csv.Sniffer().sniff(sample, delimiters=";,")
            except csv.Error:
                # Fallback padrão caso o Sniffer falhe
                dialect = csv.excel
                dialect.delimiter = ";"
                
            reader = csv.DictReader(f, dialect=dialect)
            return [dict(row) for row in reader]

    def _parse_json(self, file_path: Path) -> List[Dict[str, str]]:
        """
        Faz a leitura de arquivos JSON. Garante que o retorno seja 
        sempre uma lista de dicionários de strings (para padronizar com HTML/CSV).
        """
        with open(file_path, "r", encoding="utf-8") as f:
            data = json.load(f)
            
        if isinstance(data, list):
            # Converte chaves e valores para string para manter compatibilidade no ETLService
            return [{str(k): str(v) for k, v in item.items()} for item in data]
        elif isinstance(data, dict):
            return [{str(k): str(v) for k, v in data.items()}]
        else:
            return []