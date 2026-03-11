#!/usr/bin/env bash
# run-remote.sh — Ejecuta un experimento de autoresearch en Ubuntu (RTX 3090) desde Lenovo
#
# Uso:
#   ./run-remote.sh              → experimento completo
#   ./run-remote.sh --prepare-only  → solo descargar datos en Ubuntu (primera vez)
#
# La idea:
#   1. Copia el código a /tmp/autoresearch-SESSION/ en Ubuntu
#   2. Instala uv si no está
#   3. Ejecuta training vía SSH
#   4. Trae run.log de vuelta a Lenovo
#   5. NO limpia — usa cleanup-ubuntu.sh cuando quieras

set -euo pipefail

# ---------------------------------------------------------------------------
# Config
# ---------------------------------------------------------------------------
REMOTE="ubuntu"                                # alias SSH configurado en ~/.ssh/config
SESSION_ID="autoresearch-$(date +%Y%m%d-%H%M%S)"
REMOTE_DIR="/tmp/${SESSION_ID}"
LOCAL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PARENT_DIR="$(dirname "${LOCAL_DIR}")"
PREPARE_ONLY="${1:-}"

# Colores para output
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
info()    { echo -e "${GREEN}[run-remote]${NC} $*"; }
warn()    { echo -e "${YELLOW}[run-remote]${NC} $*"; }
error()   { echo -e "${RED}[run-remote]${NC} $*" >&2; exit 1; }

# ---------------------------------------------------------------------------
# Paso 0: Verificar VRAM disponible en Ubuntu
# ---------------------------------------------------------------------------
info "Verificando VRAM disponible en Ubuntu..."
VRAM_FREE=$(ssh "${REMOTE}" "nvidia-smi --query-gpu=memory.free --format=csv,noheader,nounits" 2>/dev/null || echo "0")
info "VRAM libre en Ubuntu: ${VRAM_FREE} MiB"

if [ "${VRAM_FREE}" -lt 8000 ] 2>/dev/null; then
    warn "VRAM libre < 8GB. Puede ser que Ollama/Qwen esté usando la GPU."
    warn "Para pausar Ollama: ssh ubuntu 'sudo systemctl stop ollama'"
    warn "Para reanudar después: ssh ubuntu 'sudo systemctl start ollama'"
    read -p "¿Continuar de todos modos? [s/N] " -n 1 -r
    echo
    [[ $REPLY =~ ^[SsYy]$ ]] || exit 1
fi

# ---------------------------------------------------------------------------
# Paso 1: Instalar uv en Ubuntu si no está
# ---------------------------------------------------------------------------
info "Verificando uv en Ubuntu..."
if ! ssh "${REMOTE}" "which uv > /dev/null 2>&1"; then
    warn "uv no encontrado en Ubuntu. Instalando..."
    ssh "${REMOTE}" "curl -LsSf https://astral.sh/uv/install.sh | sh"
    info "uv instalado en Ubuntu."
else
    info "uv ya está disponible en Ubuntu."
fi

# ---------------------------------------------------------------------------
# Paso 2: Crear directorio de sesión en Ubuntu y copiar código
# ---------------------------------------------------------------------------
info "Creando sesión: ${SESSION_ID}"
info "Directorio remoto: ${REMOTE_DIR}"

ssh "${REMOTE}" "mkdir -p ${REMOTE_DIR}"

# Copiar archivos de la sección Karpathy (el código que corre)
info "Copiando código a Ubuntu..."
rsync -av --progress \
    "${PARENT_DIR}/1-karpathy-autoresearch/prepare.py" \
    "${PARENT_DIR}/1-karpathy-autoresearch/pyproject.toml" \
    "${PARENT_DIR}/1-karpathy-autoresearch/.python-version" \
    "${PARENT_DIR}/1-karpathy-autoresearch/uv.lock" \
    "${LOCAL_DIR}/train-rtx3090.py" \
    "${REMOTE}:${REMOTE_DIR}/"

# Renombramos train-rtx3090.py a train.py en el remoto (prepare.py no lo importa, pero uv run train.py es el comando)
ssh "${REMOTE}" "cp ${REMOTE_DIR}/train-rtx3090.py ${REMOTE_DIR}/train.py"

# ---------------------------------------------------------------------------
# Paso 3: Instalar dependencias en Ubuntu (primera vez: descarga ~2GB de PyTorch)
# ---------------------------------------------------------------------------
info "Instalando dependencias con uv sync..."
ssh "${REMOTE}" "cd ${REMOTE_DIR} && ~/.local/bin/uv sync --no-dev" || \
ssh "${REMOTE}" "cd ${REMOTE_DIR} && uv sync --no-dev"

# ---------------------------------------------------------------------------
# Paso 4: Si --prepare-only, descargar datos y salir
# ---------------------------------------------------------------------------
if [ "${PREPARE_ONLY}" = "--prepare-only" ]; then
    info "Modo --prepare-only: descargando datos y tokenizer en Ubuntu..."
    ssh "${REMOTE}" "cd ${REMOTE_DIR} && ~/.local/bin/uv run prepare.py --num-shards 8" || \
    ssh "${REMOTE}" "cd ${REMOTE_DIR} && uv run prepare.py --num-shards 8"
    info "Datos preparados. Ubuntu cache: ~/.cache/autoresearch/"
    info "Para limpiar después: ./cleanup-ubuntu.sh ${SESSION_ID}"
    echo "${SESSION_ID}" > "${LOCAL_DIR}/.last-session"
    exit 0
fi

# ---------------------------------------------------------------------------
# Paso 5: Verificar que los datos existen en Ubuntu
# ---------------------------------------------------------------------------
info "Verificando datos en Ubuntu..."
SHARD_COUNT=$(ssh "${REMOTE}" "ls ~/.cache/autoresearch/data/*.parquet 2>/dev/null | wc -l" || echo "0")
if [ "${SHARD_COUNT}" -lt 10 ]; then
    warn "Pocos shards en Ubuntu (${SHARD_COUNT}). ¿Ya corriste --prepare-only?"
    warn "Ejecuta: ./run-remote.sh --prepare-only"
    error "Datos insuficientes para training."
fi
info "Shards disponibles: ${SHARD_COUNT}"

# ---------------------------------------------------------------------------
# Paso 6: Ejecutar training
# ---------------------------------------------------------------------------
info "Iniciando training (5 min + compilación ~3-5 min)..."
info "Output → ${LOCAL_DIR}/run.log"

# Training en Ubuntu, output streameado a run.log local
ssh "${REMOTE}" "cd ${REMOTE_DIR} && ~/.local/bin/uv run train.py 2>&1" | \
    tee "${LOCAL_DIR}/run.log" || \
ssh "${REMOTE}" "cd ${REMOTE_DIR} && uv run train.py > ${REMOTE_DIR}/run.log 2>&1" && \
    rsync -av "${REMOTE}:${REMOTE_DIR}/run.log" "${LOCAL_DIR}/run.log"

# ---------------------------------------------------------------------------
# Paso 7: Mostrar resultados
# ---------------------------------------------------------------------------
echo ""
info "=== RESULTADOS ==="
grep "^val_bpb:\|^peak_vram_mb:\|^num_params_M:\|^depth:" "${LOCAL_DIR}/run.log" 2>/dev/null || \
    { warn "No se encontraron métricas. Revisar run.log."; tail -20 "${LOCAL_DIR}/run.log"; }

echo ""
info "Sesión completada: ${SESSION_ID}"
info "Para limpiar Ubuntu: ./cleanup-ubuntu.sh ${SESSION_ID}"
info "Para registrar resultado: editar results.tsv en este directorio"
echo "${SESSION_ID}" > "${LOCAL_DIR}/.last-session"
