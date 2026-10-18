import os
import shutil
from pathlib import Path
from fastapi import FastAPI, UploadFile, File, HTTPException
from fastapi.middleware.cors import CORSMiddleware

# Imports das nossas camadas (DDD)
# OBS: Se você manteve a pasta como 'infraestructure' com 'e', ajuste aqui!
from src.infrastructure.mongo_repository import MongoRepository
from src.infrastructure.parsers import SmartReportParser
from src.application.etl_service import ETLService

# Criação da instância da API
app = FastAPI(
    title="SEMOB SCS - ETL & Admin API",
    description="API de ingestão e processamento de relatórios de transporte da SEMOB.",
    version="1.0.0"
)

# Configuração essencial para permitir que o Flutter converse com esta API
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Em produção, substitua "*" pela URL real do Flutter Web
    allow_credentials=True,
    allow_methods=["*"],  # Permite POST, GET, OPTIONS, etc.
    allow_headers=["*"],
)

# Inicializamos o repositório do MongoDB (Singleton)
repo = MongoRepository()

@app.on_event("startup")
async def startup_event():
    """Executado quando a API sobe. Garante que os índices do banco estejam criados."""
    repo.ensure_indexes()

@app.post("/api/v1/admin/upload")
async def upload_report(file: UploadFile = File(...)):
    """
    Endpoint principal para o Modo Admin.
    1. Recebe o arquivo (HTML, CSV, JSON).
    2. Salva temporariamente no disco.
    3. Passa para o ETLService extrair e limpar os dados.
    4. Salva o resultado limpo no MongoDB.
    """
    
    # 1. Cria a pasta temporária para salvar o arquivo cru (Raw)
    temp_dir = Path("data/raw_temp")
    temp_dir.mkdir(parents=True, exist_ok=True)
    file_path = temp_dir / file.filename

    # 2. Salva fisicamente o arquivo enviado pelo Flutter
    try:
        with open(file_path, "wb") as buffer:
            shutil.copyfileobj(file.file, buffer)
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Falha ao salvar arquivo no disco: {str(e)}")

    # 3. Prepara as ferramentas de ETL
    parser = SmartReportParser()
    etl_service = ETLService(parser)

    # 4. Executa a orquestração do ETL
    resultado = etl_service.process_file(file_path)

    if resultado["status"] == "error":
        os.remove(file_path) # Limpa o arquivo inútil
        raise HTTPException(status_code=400, detail=resultado["message"])

    # 5. Descobre para qual coleção do banco os dados devem ir
    colecao_nome = resultado["collection"]
    documentos = resultado["docs"]
    
    if colecao_nome == "consolidado_diario":
        colecao = repo.consolidado_diario
    elif colecao_nome == "operacao_linhas":
        colecao = repo.operacao_linhas
    else:
        os.remove(file_path)
        raise HTTPException(status_code=500, detail="Coleção de banco de dados desconhecida.")

    # 6. Salva ou atualiza no MongoDB (Bulk Upsert)
    linhas_afetadas = repo.bulk_upsert(colecao, documentos)

    # (Opcional) Limpa o arquivo temporário após o sucesso no banco
    # os.remove(file_path)

    return {
        "status": "sucesso",
        "arquivo": file.filename,
        "tipo_detectado": resultado["tipo"],
        "linhas_processadas": len(documentos),
        "documentos_salvos_ou_atualizados": linhas_afetadas,
        "colecao_destino": colecao_nome
    }