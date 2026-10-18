import pytest
from src.domain.sanitizers import DataSanitizer
from src.domain.entities import DetectorRelatorio, TipoRelatorio

class TestDataSanitizer:
    """Suíte de testes de caixa branca para a limpeza de dados."""

    def test_clean_float_formato_brasileiro(self):
        resultado = DataSanitizer.clean_float("1.803,2")
        assert resultado == 1803.2

    def test_clean_float_vazio_retorna_zero(self):
        assert DataSanitizer.clean_float("") == 0.0
        assert DataSanitizer.clean_float("   ") == 0.0

    def test_clean_int_com_ponto_de_milhar(self):
        resultado = DataSanitizer.clean_int("32.343")
        assert resultado == 32343

    def test_parse_date_br_data_valida(self):
        resultado = DataSanitizer.parse_date_br("01/09/2026")
        assert resultado == "2026-09-01"

    def test_parse_date_br_texto_invalido_retorna_none(self):
        resultado = DataSanitizer.parse_date_br("Total Geral")
        assert resultado is None

    def test_parse_departures_string_valida(self):
        resultado = DataSanitizer.parse_departures(" 35 > 55 > 56 ")
        assert resultado == [35, 55, 56]


class TestDetectorRelatorio:
    """Suíte de testes de caixa branca para a identificação de relatórios (DDD)."""

    def test_identifica_relatorio_fcv_pelos_cabecalhos(self):
        cabecalhos = ["Data", "manha_p", "manha_r", "tarde_p", "tarde_r"]
        tipo = DetectorRelatorio.identificar_por_cabecalho(cabecalhos)
        assert tipo == TipoRelatorio.FCV

    def test_identifica_relatorio_desconhecido(self):
        cabecalhos = ["ColunaInvalida1", "ColunaInvalida2"]
        tipo = DetectorRelatorio.identificar_por_cabecalho(cabecalhos)
        assert tipo == TipoRelatorio.DESCONHECIDO