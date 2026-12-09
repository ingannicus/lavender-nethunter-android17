#!/bin/bash
# setup-local-model.sh — prepara il modello locale nel chroot Kali.
# Uso:
#   setup-local-model.sh            installa dipendenze, compila, scarica, avvia
#   setup-local-model.sh --check    controlla senza modificare niente
#   setup-local-model.sh --model    salta la compilazione, solo download+avvio
set -euo pipefail

SELF_DIR="$(cd "$(dirname "$0")" && pwd)"
export PATH="$SELF_DIR:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"

MODEL_DIR="${NH_AI_MODEL_DIR:-/opt/nethunter-ai/models}"
BIN_DIR="/usr/local/bin"
MODE="full"

case "${1:-}" in
    --check) MODE="check" ;;
    --model|--model-only) MODE="model" ;;
    -h|--help)
        cat <<'EOT'
Uso:
  setup-local-model.sh            installa dipendenze, compila, scarica, avvia
  setup-local-model.sh --check    controlla senza modificare niente
  setup-local-model.sh --model    salta la compilazione, solo download+avvio

Profili:  NH_AI_PROFILE=instruct|small|coder
Cartella: NH_AI_MODEL_DIR=/opt/nethunter-ai/models
EOT
        exit 0 ;;
    "") ;;
    *) echo "Opzione sconosciuta: $1 (usa --help)" >&2; exit 2 ;;
esac

MODEL_NAME="${NH_AI_MODEL_NAME:-Qwen2.5-1.5B-Instruct-Q4_0.gguf}"
MODEL_URL="${NH_AI_MODEL_URL:-https://huggingface.co/bartowski/Qwen2.5-1.5B-Instruct-GGUF/resolve/main/Qwen2.5-1.5B-Instruct-Q4_0.gguf}"
case "${NH_AI_PROFILE:-instruct}" in
    small) MODEL_NAME=Qwen2.5-0.5B-Instruct-Q4_0.gguf
           MODEL_URL=https://huggingface.co/bartowski/Qwen2.5-0.5B-Instruct-GGUF/resolve/main/Qwen2.5-0.5B-Instruct-Q4_0.gguf ;;
    coder) MODEL_NAME=Qwen2.5-Coder-1.5B-Instruct-Q4_0.gguf
           MODEL_URL=https://huggingface.co/bartowski/Qwen2.5-Coder-1.5B-Instruct-GGUF/resolve/main/Qwen2.5-Coder-1.5B-Instruct-Q4_0.gguf ;;
esac

say()  { printf '%s\n' "$*"; }
warn() { printf 'ATTENZIONE: %s\n' "$*" >&2; }
fail() { printf 'ERRORE: %s\n' "$*" >&2; exit 1; }

have() { command -v "$1" >/dev/null 2>&1; }

# ---------------------------------------------------------------- controlli ---
MISSING=""
for c in curl git cmake make cc python3; do
    have "$c" || MISSING="$MISSING $c"
done

say "== controllo ambiente"
say "   utente:      $(id -un) (uid $(id -u))"
say "   kernel:      $(uname -m)"
say "   spazio /opt: $(df -hP /opt 2>/dev/null | awk 'NR==2 {print $4}') liberi su /opt"
say "   spazio /tmp: $(df -hP /tmp 2>/dev/null | awk 'NR==2 {print $4}') liberi su /tmp"
[ -z "$MISSING" ] && say "   comandi:     tutti presenti" || say "   mancano:    $MISSING"

SPACE_KB=$(df -Pk /opt 2>/dev/null | awk 'NR==2 {print $4}')
[ -n "${SPACE_KB:-}" ] && [ "$SPACE_KB" -lt 3000000 ] && warn "servono almeno 3 GB liberi in /opt (compilazione + modello)"

if have curl; then
    if curl -sfI -m 10 https://huggingface.co >/dev/null 2>&1; then
        say "   rete:        ok (huggingface.co raggiungibile)"
        NET=1
    else
        warn "huggingface.co non raggiungibile: il download del modello fallirà"
        NET=0
    fi
else
    NET=0
fi

if [ -x "$BIN_DIR/llama-server" ]; then
    say "   llama.cpp:   già installato ($BIN_DIR/llama-server)"
    BUILT=1
else
    say "   llama.cpp:   da compilare"
    BUILT=0
fi

if [ "$MODE" = check ]; then
    say
    say "Controllo finito. Nessuna modifica fatta."
    [ -z "$MISSING" ] || { say "Installa i comandi mancanti: apt install git cmake build-essential curl python3"; exit 1; }
    [ "$NET" = 1 ] || exit 1
    exit 0
fi

# ------------------------------------------------------------- installazione --
[ "$(id -u)" -eq 0 ] || fail "serve root: lancia con sudo, oppure come root nel chroot"
have apt-get || fail "apt-get non trovato: questo script gira nel chroot Kali, non su Android"

if [ -n "$MISSING" ]; then
    say "== 1/4 installo le dipendenze (apt)"
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -qq || fail "apt-get update fallito: manca la rete? controlla 'ping -c1 http.kali.org' e /etc/resolv.conf"
    MISSING_OK=0
    if apt-get install -y git cmake make gcc g++ python3 curl; then
        MISSING_OK=1
    else
        # se i repository non hanno Kali, lo aggiungo e riprovo una volta
        if ! grep -qs 'kali-rolling' /etc/apt/sources.list /etc/apt/sources.list.d/* 2>/dev/null; then
            say "   aggiungo il repository Kali ufficiale e riprovo"
            echo "deb http://http.kali.org/kali kali-rolling main contrib non-free non-free-firmware" >> /etc/apt/sources.list
            apt-get update -qq || true
            apt-get install -y git cmake make gcc g++ python3 curl && MISSING_OK=1
        fi
        # se ora i comandi ci sono tutti, vado avanti lo stesso
        if [ "$MISSING_OK" = 0 ]; then
            MISSING=""
            for c in curl git cmake make cc python3; do have "$c" || MISSING="$MISSING $c"; done
            [ -z "$MISSING" ] || fail "apt-get install fallito (mancano:$MISSING): libera spazio o ripara apt ('apt --fix-broken install')"
            say "   apt non ha installato, ma i comandi ci sono: continuo"
        fi
    fi
    # i certificati servono solo per https: se non li trova, continuo
    apt-get install -y ca-certificates >/dev/null 2>&1 || \
        say "   nota: ca-certificates non trovato, continuo lo stesso"
fi

say "== 2/4 compilo llama.cpp (20-60 minuti su questo telefono)"
if [ "$BUILT" = 0 ] && [ "$MODE" != model ]; then
    rm -rf /tmp/llama.cpp
    git clone --depth 1 https://github.com/ggml-org/llama.cpp /tmp/llama.cpp \
        || fail "git clone fallito: rete o spazio in /tmp"
    cmake -S /tmp/llama.cpp -B /tmp/llama.cpp/build \
        -DCMAKE_BUILD_TYPE=Release -DLLAMA_CURL=OFF -DLLAMA_BUILD_TESTS=OFF \
        || fail "cmake non riesce a configurare: manca un compilatore o una libreria"
    cmake --build /tmp/llama.cpp/build --config Release --target llama-server llama-cli -j"$(nproc)" \
        || fail "compilazione fallita: di solito è RAM esaurita, riprova con -j2"
    install -m 755 /tmp/llama.cpp/build/bin/llama-server "$BIN_DIR/llama-server" \
        || fail "non riesco a copiare llama-server in $BIN_DIR"
    install -m 755 /tmp/llama.cpp/build/bin/llama-cli "$BIN_DIR/llama-cli" || true
fi
[ -x "$BIN_DIR/llama-server" ] || fail "llama-server assente: usa --model solo se l'hai già installato"

say "== 3/4 scarico il modello ($MODEL_NAME)"
mkdir -p "$MODEL_DIR" || fail "non posso creare $MODEL_DIR"
printf '%s\n' "$MODEL_NAME" > "$MODEL_DIR/.current"
if [ -s "$MODEL_DIR/$MODEL_NAME" ]; then
    say "   già presente, salto il download"
else
    [ "$NET" = 1 ] || fail "serve la rete per scaricare il modello"
    say "   quantita: circa 400 MB (0,5B) oppure 1 GB (1,5B)"
    if [ -f "$MODEL_DIR/$MODEL_NAME.part" ]; then
        say "   riprendo da: $(du -h "$MODEL_DIR/$MODEL_NAME.part" | cut -f1) gia scaricati"
    fi
    say "   barra: percentuale, megabyte, velocita e tempo che manca"
    curl -L --progress-bar --retry 3 --retry-delay 2 -C - \
        -o "$MODEL_DIR/$MODEL_NAME.part" "$MODEL_URL" \
        || fail "download fallito: controlla rete e spazio in $MODEL_DIR"
    mv "$MODEL_DIR/$MODEL_NAME.part" "$MODEL_DIR/$MODEL_NAME"
fi
SIZE=$(stat -c %s "$MODEL_DIR/$MODEL_NAME" 2>/dev/null || echo 0)
[ "$SIZE" -gt 100000000 ] || fail "file del modello troppo piccolo ($SIZE byte): download incompleto, cancellalo e riprova"
say "   $(du -h "$MODEL_DIR/$MODEL_NAME" | cut -f1) in $MODEL_DIR/$MODEL_NAME"

say "== 4/4 avvio il server su 127.0.0.1"
SERVE="$SELF_DIR/nh-ai-serve"
[ -x "$SERVE" ] || SERVE="$(command -v nh-ai-serve || true)"
[ -n "$SERVE" ] || fail "nh-ai-serve non trovato: copialo in /usr/local/bin"
NH_AI_MODEL_PATH="$MODEL_DIR/$MODEL_NAME" "$SERVE" start \
    || fail "il server non parte: leggi /tmp/nethunter_ai/server.log"
"$SERVE" status

cat <<EOF

Fatto.
  Prova:        NetHunter_Ai "come verifico il monitor mode su wlan1?"
  Senza AI:     NetHunter_Ai --cheat nmap
  Ferma:        nh-ai-serve stop
  Modello:      $MODEL_DIR/$MODEL_NAME
EOF
