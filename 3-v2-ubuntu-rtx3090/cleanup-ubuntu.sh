#!/usr/bin/env bash
# cleanup-ubuntu.sh — Limpia los archivos temporales dejados en Ubuntu tras un experimento
#
# Uso:
#   ./cleanup-ubuntu.sh                    → limpia la última sesión (.last-session)
#   ./cleanup-ubuntu.sh autoresearch-20260311-143022  → limpia sesión específica
#   ./cleanup-ubuntu.sh --all-sessions     → limpia TODAS las sesiones /tmp/autoresearch-*
#   ./cleanup-ubuntu.sh --cache            → elimina también ~/.cache/autoresearch/ en Ubuntu
#
# Qué limpia:
#   - /tmp/autoresearch-SESSION/ en Ubuntu (código + .venv)
#   - Opcionalmente: ~/.cache/autoresearch/ en Ubuntu (datos ~2GB)

set -euo pipefail

REMOTE="ubuntu"
LOCAL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ARG="${1:-}"

GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; NC='\033[0m'
info() { echo -e "${GREEN}[cleanup]${NC} $*"; }
warn() { echo -e "${YELLOW}[cleanup]${NC} $*"; }

# Determinar qué sesión limpiar
if [ "${ARG}" = "--all-sessions" ]; then
    info "Limpiando TODAS las sesiones en Ubuntu..."
    SESSIONS=$(ssh "${REMOTE}" "ls -d /tmp/autoresearch-* 2>/dev/null || echo ''")
    if [ -z "${SESSIONS}" ]; then
        info "No hay sesiones que limpiar en /tmp/"
    else
        for s in ${SESSIONS}; do
            warn "Eliminando: ${s}"
            ssh "${REMOTE}" "rm -rf '${s}'"
        done
        info "Sesiones eliminadas."
    fi

elif [ "${ARG}" = "--cache" ]; then
    warn "Esto eliminará ~/.cache/autoresearch/ en Ubuntu (~2GB de datos de training)."
    warn "Tendrás que volver a correr prepare.py antes del próximo experimento."
    read -p "¿Confirmar? [s/N] " -n 1 -r
    echo
    [[ $REPLY =~ ^[SsYy]$ ]] || exit 1
    ssh "${REMOTE}" "rm -rf ~/.cache/autoresearch/"
    info "Cache de Ubuntu eliminado."

else
    # Sesión específica o última sesión
    if [ -n "${ARG}" ] && [ "${ARG}" != "--cache" ]; then
        SESSION_ID="${ARG}"
    elif [ -f "${LOCAL_DIR}/.last-session" ]; then
        SESSION_ID=$(cat "${LOCAL_DIR}/.last-session")
        info "Usando última sesión: ${SESSION_ID}"
    else
        warn "No se especificó sesión y no hay .last-session"
        warn "Uso: ./cleanup-ubuntu.sh [SESSION_ID|--all-sessions|--cache]"
        exit 1
    fi

    REMOTE_DIR="/tmp/${SESSION_ID}"
    info "Limpiando: ${REMOTE_DIR} en Ubuntu..."

    if ssh "${REMOTE}" "[ -d '${REMOTE_DIR}' ]" 2>/dev/null; then
        ssh "${REMOTE}" "rm -rf '${REMOTE_DIR}'"
        info "Directorio eliminado: ${REMOTE_DIR}"
    else
        warn "El directorio ${REMOTE_DIR} no existe en Ubuntu (puede que ya esté limpio)."
    fi
fi

# Resumen de lo que queda en Ubuntu
info "=== Estado actual de Ubuntu ==="
info "Sesiones /tmp/autoresearch-*:"
ssh "${REMOTE}" "ls -d /tmp/autoresearch-* 2>/dev/null && du -sh /tmp/autoresearch-* 2>/dev/null || echo '  (ninguna)'"
info "Cache ~/.cache/autoresearch/:"
ssh "${REMOTE}" "du -sh ~/.cache/autoresearch/ 2>/dev/null || echo '  (no existe)'"
