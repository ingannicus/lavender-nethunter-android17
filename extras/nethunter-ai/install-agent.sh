#!/bin/sh
# install-agent.sh — mette NH-AI Master nel chroot Kali e crea il comando breve "nhagent".
# Da lanciare come root DENTRO il chroot, oppure da Android con:
#   su -c sh /sdcard/install-agent.sh
set -eu

SELF_DIR=$(cd "$(dirname "$0")" && pwd)
BIN="${NH_BIN:-/usr/local/bin}"

[ "$(id -u)" = "0" ] || { echo "ERRORE: serve root" >&2; exit 1; }
command -v python3 >/dev/null 2>&1 || { echo "ERRORE: python3 manca (apt install python3)" >&2; exit 1; }
[ -f "$SELF_DIR/nhai-agent.py" ] || { echo "ERRORE: nhai-agent.py non trovato in $SELF_DIR" >&2; exit 1; }

printf 'NH-AI Master: copio nel chroot %s\n' "$BIN"
install -m 755 "$SELF_DIR/nhai-agent.py" "$BIN/nhai-agent.py"

cat > "$BIN/nhagent" <<'EOF'
#!/bin/sh
# nhagent — avvia, ferma o controlla NH-AI Master (pagina web locale).
set -u
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export PATH
PIDF="${NH_AGENT_PIDFILE:-/tmp/nh-agent.pid}"
APP="@@BIN@@/nhai-agent.py"
PORT="${NH_AGENT_PORT:-8099}"

vivo() { [ -f "$PIDF" ] && kill -0 "$(cat "$PIDF" 2>/dev/null)" 2>/dev/null; }

case "${1:-start}" in
start)
    command -v python3 >/dev/null 2>&1 || { echo "manca python3"; exit 1; }
    if vivo; then echo "gia attivo"; else
        if command -v setsid >/dev/null 2>&1; then
            setsid python3 "$APP" </dev/null >/tmp/nh-agent.log 2>&1 &
        else
            nohup python3 "$APP" </dev/null >/tmp/nh-agent.log 2>&1 &
        fi
        echo $! > "$PIDF"
        sleep 1
        vivo || { echo "non parte; vedi /tmp/nh-agent.log"; exit 1; }
    fi
    echo "Apri nel browser del telefono:  http://127.0.0.1:$PORT"
    echo "Dal PC:  adb forward tcp:$PORT tcp:$PORT  poi  http://127.0.0.1:$PORT"
    command -v nh-ai-serve >/dev/null 2>&1 && nh-ai-serve status
    ;;
stop)
    if vivo; then kill "$(cat "$PIDF")" && rm -f "$PIDF" && echo "fermato"; else echo "non era attivo"; fi
    ;;
status)
    if vivo; then echo "attivo su http://127.0.0.1:$PORT"; else echo "spento"; fi
    command -v nh-ai-serve >/dev/null 2>&1 && nh-ai-serve status
    ;;
*)
    echo "Uso: nhagent <start|stop|status>" >&2; exit 2 ;;
esac
EOF

chmod 755 "$BIN/nhagent"
sed "s|@@BIN@@|$BIN|g" "$BIN/nhagent" > "$BIN/nhagent.new" && mv "$BIN/nhagent.new" "$BIN/nhagent" && chmod 755 "$BIN/nhagent"
echo "Fatto."
echo "  1. nh-ai-serve start      (accende il modello locale)"
echo "  2. nhagent start          (accende la pagina)"
echo "  3. Nel browser del telefono: http://127.0.0.1:8099"
