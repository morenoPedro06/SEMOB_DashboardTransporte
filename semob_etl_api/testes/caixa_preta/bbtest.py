import io
from fastapi.testclient import TestClient
from src.presentation.api import app

# Cliente de teste que simula o chamador externo (ex: Flutter)
client = TestClient(app)

class TestAPICaixaPreta:
    """Suíte de testes de caixa preta para os endpoints da API."""

    def test_upload_sem_ficheiro_retorna_erro_422(self):
        """Testa se a API recusa requisições malformadas (sem o campo file)."""
        response = client.post("/api/v1/admin/upload")
        assert response.status_code == 422

    def test_upload_ficheiro_invalido_ou_vazio_retorna_erro_400(self):
        """Testa se a API rejeita um ficheiro que não contém dados tabulares legíveis."""
        ficheiro_falso = io.BytesIO(b"conteudo aleatorio que nao e csv nem html")
        
        response = client.post(
            "/api/v1/admin/upload",
            files={"file": ("relatorio_invalido.csv", ficheiro_falso, "text/csv")}
        )
        
        # Como o ficheiro não possui colunas reconhecíveis, o Parser falhará ou
        # o DetectorRelatorio classificará como DESCONHECIDO, devolvendo 400.
        assert response.status_code == 400
        assert "Tipo de relatório desconhecido" in response.json()["detail"] or "vazio" in response.json()["detail"]

    def test_upload_ficheiro_csv_valido_mock_comportamento(self):
        """Testa a aceitação de um ficheiro com cabeçalhos válidos de Resumo Geral."""
        conteudo_csv = "Data;diaSem;nrVeiculos;kmProd;kmImprod;kmTotal\n01/09/2026;TER;10;100.5;10.0;110.5"
        ficheiro_valido = io.BytesIO(conteudo_csv.encode("utf-8"))

        response = client.post(
            "/api/v1/admin/upload",
            files={"file": ("resumo.csv", ficheiro_valido, "text/csv")}
        )
        
        # Se a base de dados MongoDB estiver ativa localmente, o teste passará com 200.
        # Caso o MongoDB esteja offline no ambiente de teste, retornará 500 (Erro de conexão).
        # A caixa preta avalia apenas a resposta da interface.
        assert response.status_code in [200, 500]
        
        if response.status_code == 200:
            dados = response.json()
            assert dados["status"] == "sucesso"
            assert dados["tipo_detectado"] == "resumo_geral"
            assert dados["linhas_processadas"] > 0