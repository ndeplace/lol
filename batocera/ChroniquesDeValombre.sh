#!/bin/bash
# Script de lancement Batocera (Port) pour Chroniques de Valombre

GAME_DIR="$(cd "$(dirname "$0")/chroniques_de_valombre" && pwd)"

# Detection automatique de l'architecture (ARM64 pour Raspberry Pi / SBC, x86_64 pour PC)
ARCH="$(uname -m)"
if [ "$ARCH" = "aarch64" ] || [ "$ARCH" = "arm64" ]; then
    GAME_BIN="${GAME_DIR}/ChroniquesDeValombre.arm64"
    FALLBACK_BIN="${GAME_DIR}/ChroniquesDeValombre.x86_64"
else
    GAME_BIN="${GAME_DIR}/ChroniquesDeValombre.x86_64"
    FALLBACK_BIN="${GAME_DIR}/ChroniquesDeValombre.arm64"
fi

if [ ! -f "$GAME_BIN" ] && [ -f "$FALLBACK_BIN" ]; then
    GAME_BIN="$FALLBACK_BIN"
fi

if [ ! -f "$GAME_BIN" ]; then
    echo "Erreur : binaire introuvable dans ${GAME_DIR} (arch=${ARCH})" >&2
    exit 1
fi

# Dossier officiel des sauvegardes Batocera (persistant entre mises a jour)
export VALOMBRE_SAVE_DIR="/userdata/saves/chroniques_de_valombre"
mkdir -p "$VALOMBRE_SAVE_DIR"

# Rend le binaire executable automatiquement (utile apres copie via Samba/macOS)
chmod +x "$GAME_BIN" 2>/dev/null || true

# Fallback via /tmp si /userdata est monte en noexec (exFAT / FAT32)
RUN_BIN="$GAME_BIN"
if [ ! -x "$RUN_BIN" ]; then
    RUN_BIN="/tmp/$(basename "$GAME_BIN")"
    cp "$GAME_BIN" "$RUN_BIN" && chmod +x "$RUN_BIN"
fi

cd "$GAME_DIR" || exit 1
exec "$RUN_BIN" --fullscreen --save-dir="$VALOMBRE_SAVE_DIR" "$@"
