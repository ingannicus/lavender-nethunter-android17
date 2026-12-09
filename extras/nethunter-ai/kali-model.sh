#!/bin/sh
# kali-model.sh - installa il modello AI locale dentro il chroot Kali.
# Una riga sola, nel terminale NetHunter (che e gia root):
#   curl -sL https://raw.githubusercontent.com/ingannicus/lavender-nethunter-android17/main/extras/nethunter-ai/kali-model.sh | sh
#
# Scarica nh-ai-serve e setup-local-model.sh, poi lancia l'installazione:
# dipendenze apt, compilazione di llama.cpp, download del modello, avvio.
#
# Profilo piccolo (0,5B, circa 400 MB) per telefoni da 3 GB di RAM:
#   NH_AI_PROFILE=small curl -sL <indirizzo> | sh
# Profilo normale (1,5B, circa 1 GB):  NH_AI_PROFILE=instruct
set -eu

BASE_RAW="https://raw.githubusercontent.com/ingannicus/lavender-nethunter-android17/main/extras/nethunter-ai"
BASE_CDN="https://cdn.jsdelivr.net/gh/ingannicus/lavender-nethunter-android17@main/extras/nethunter-ai"
BIN="${NHAI_BIN:-/usr/local/bin}"
PROFILE="${NH_AI_PROFILE:-small}"

# cmake serve davvero? anche un cmake presente puo essere rotto (senza moduli)
cmake_ok() {
    command -v cmake >/dev/null 2>&1 || return 1
    cmake --version 2>&1 | grep -q CMAKE_ROOT && return 1
    return 0
}

# cmake gia compilato: serve quando apt e rotto (pacchetti a meta)
installa_cmake() {
    case "$(uname -m)" in
        aarch64|arm64) arch=linux-aarch64 ;;
        armv7l|armhf)  arch=linux-armv7l ;;
        x86_64)        arch=linux-x86_64 ;;
        *) echo "ERRORE: architettura non supportata: $(uname -m)"; return 1 ;;
    esac
    ver=3.31.6
    url="https://github.com/Kitware/CMake/releases/download/v$ver/cmake-$ver-$arch.tar.gz"
    home="${NHAI_CMAKE_HOME:-/opt/cmake}"
    if [ -x "$home/bin/cmake" ] && ls -d "$home"/share/cmake-* >/dev/null 2>&1; then
        echo "   uso il cmake gia scompattato in $home"
    else
        echo "   scarico cmake $ver ($arch, circa 50 MB)"
        curl -fL --progress-bar -o /tmp/cmake.tar.gz "$url" || {
            echo "ERRORE: download di cmake fallito"; return 1; }
        rm -rf "$home" && mkdir -p "$home"
        tar -xzf /tmp/cmake.tar.gz -C "$home" --strip-components=1 || {
            echo "ERRORE: non riesco a scompattare cmake"; return 1; }
    fi
    pref="${NHAI_PREFIX:-/usr/local}"
    mkdir -p "$pref/bin" "$pref/share"

    # cmake cerca i suoi moduli in <prefisso>/share/cmake-3.31: li copio anche
    # la cartella si chiama per esempio cmake-3.31 (senza la parte finale della versione)
    sdir=$(ls -d "$home"/share/cmake-* 2>/dev/null | head -1)
    [ -n "$sdir" ] || { echo "ERRORE: i moduli di cmake non ci sono in $home/share"; return 1; }
    sbase=$(basename "$sdir")

    rm -f "$pref"/bin/cmake "$pref"/bin/ctest
    install -m 755 "$home/bin/cmake" "$pref/bin/cmake" || return 1
    [ -x "$home/bin/ctest" ] && install -m 755 "$home/bin/ctest" "$pref/bin/ctest"
    rm -rf "$pref/share/$sbase"
    cp -r "$sdir" "$pref/share/" || return 1

    # la prova vera: senza moduli cmake stampa "Could not find CMAKE_ROOT"
    if "$pref/bin/cmake" --version 2>&1 | grep -q CMAKE_ROOT; then
        echo "   i moduli non si trovano, uso un lanciatore"
        rm -f "$pref/bin/cmake"
        printf '#!/bin/sh\nexec %s/bin/cmake "$@"\n' "$home" > "$pref/bin/cmake"
        chmod 755 "$pref/bin/cmake"
    fi
    if "$pref/bin/cmake" --version 2>&1 | grep -q CMAKE_ROOT; then
        echo "ERRORE: cmake non trova i suoi moduli in $pref"
        return 1
    fi
    echo "   cmake pronto: $("$pref/bin/cmake" --version 2>/dev/null | head -1)"
}

# scarica un file da raw o dal CDN; rifiuta le risposte troppo piccole (pagine di errore)
scarica() {
    nome="$1"
    dest="$2"
    for base in "$BASE_RAW" "$BASE_CDN"; do
        if curl -fsSL -o "$dest" "$base/$nome" 2>/dev/null; then
            dim=$(wc -c < "$dest" 2>/dev/null || echo 0)
            if [ "$dim" -gt 500 ]; then
                echo "   $nome: $dim byte"
                return 0
            fi
        fi
    done
    echo "ERRORE: non riesco a scaricare $nome (raw e CDN hanno risposto male)" >&2
    return 1
}

[ "$(id -u)" = "0" ] || { echo "ERRORE: serve root. Usa il terminale NetHunter (icona #)."; exit 1; }
command -v curl >/dev/null 2>&1 || { echo "ERRORE: manca curl. Prova: apt install -y curl"; exit 1; }
mkdir -p "$BIN"

echo "1/3 scarico gli script in $BIN"
scarica nh-ai-serve "$BIN/nh-ai-serve" || exit 1
scarica setup-local-model.sh "$BIN/setup-local-model.sh" || exit 1
chmod 755 "$BIN/nh-ai-serve" "$BIN/setup-local-model.sh"

echo "2/3 controllo l'ambiente"
if ! "$BIN/setup-local-model.sh" --check >/tmp/nhai-check.log 2>&1; then
    cat /tmp/nhai-check.log
    echo ""
    echo "2b/3 installo i comandi mancanti con apt"
    export DEBIAN_FRONTEND=noninteractive

    # se la lista dei pacchetti non ha Kali, la aggiungo (capita sui chroot vecchi)
    if ! apt-cache policy cmake 2>/dev/null | grep -q 'Candidate: [0-9]'; then
        if ! grep -qs 'kali-rolling' /etc/apt/sources.list /etc/apt/sources.list.d/* 2>/dev/null; then
            echo "   aggiungo il repository Kali ufficiale"
            echo "deb http://http.kali.org/kali kali-rolling main contrib non-free non-free-firmware" >> /etc/apt/sources.list
        fi
    fi

    apt-get update >/tmp/nhai-apt.log 2>&1 || true
    if apt-get install -y git cmake make gcc g++ python3 curl >>/tmp/nhai-apt.log 2>&1; then
        # i certificati non servono a tutti: se mancano, non fermano l'installazione
        apt-get install -y ca-certificates >>/tmp/nhai-apt.log 2>&1 || \
            echo "   nota: ca-certificates non installato, continuo (curl funziona gia)"
        "$BIN/setup-local-model.sh" --check || {
            echo "ERRORE: manca ancora qualcosa (vedi sopra)."; exit 1; }
    else
        echo "   apt non riesce (pacchetti a meta). Ultime righe:"
        tail -n 4 /tmp/nhai-apt.log | sed 's/^/     /'
        echo "   passo a cmake gia compilato, senza apt"
        if ! cmake_ok; then
            installa_cmake || { echo "ERRORE: non riesco a preparare cmake."; exit 1; }
        fi
        "$BIN/setup-local-model.sh" --check || { echo "ERRORE: vedi sopra."; exit 1; }
    fi
fi

# se cmake manca o e rotto (per esempio la vecchia copia senza moduli)
if ! cmake_ok; then
    echo "2c/3 cmake non funziona: preparo quello gia compilato"
    installa_cmake || exit 1
    cmake_ok || { echo "ERRORE: cmake ancora rotto."; exit 1; }
fi

echo "3/3 installo. Profilo: $PROFILE. Ci vuole tempo: 20-60 minuti."
echo "    Tieni il telefono in carica e lo schermo acceso."
echo ""

# ogni minuto una riga con il tempo passato e i megabyte scaricati
(
    min=0
    while true; do
        sleep 60
        min=$((min + 1))
        PART=$(ls /opt/nethunter-ai/models/*.part 2>/dev/null | head -1)
        FULL=$(ls /opt/nethunter-ai/models/*.gguf 2>/dev/null | head -1)
        if [ -n "$PART" ] && [ -f "$PART" ]; then
            echo "   [$min min] scaricato: $(du -h "$PART" | cut -f1)"
        elif [ -n "$FULL" ] && [ -f "$FULL" ]; then
            echo "   [$min min] modello sul telefono: $(du -h "$FULL" | cut -f1). Sto compilando o avviando."
        else
            echo "   [$min min] lavoro in corso (dipendenze o compilazione di llama.cpp)"
        fi
    done
) &
MON=$!
trap 'kill $MON 2>/dev/null' EXIT INT TERM

NH_AI_PROFILE="$PROFILE" HOME=/root "$BIN/setup-local-model.sh" || {
    echo ""
    echo "Installazione non riuscita. Ultime righe del log del server:"
    tail -n 15 /tmp/nethunter_ai/server.log 2>/dev/null || echo "(nessun log)"
    exit 1
}

echo ""
echo "Fatto. Prova cosi:"
echo "  nh-ai-serve status"
echo "  poi nella pagina http://127.0.0.1:8099 chiedi un piano."
