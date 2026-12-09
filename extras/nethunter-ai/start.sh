#!/system/bin/sh
# start.sh — avvia il modello e la pagina di NH-AI Master nel chroot Kali.
# Lo lancia l'app come root. Si puo lanciare anche a mano: su -c "sh /sdcard/start.sh"
# Per i test: NH_BASE=/tmp/finto sh start.sh
BASE="${NH_BASE:-/data/local/nhsystem}"

D=""
for c in "$BASE"/kali-*; do
    if [ -d "$c/root" ]; then D="$c"; break; fi
done
if [ -z "$D" ]; then
    echo "ERRORE: nessun chroot Kali in $BASE"
    exit 1
fi
echo "chroot: $D"
if [ ! -f "$D/root/usr/local/bin/nhai-agent.py" ]; then
    echo "ERRORE: agente assente. Prima tocca 'Installa nel chroot'."
    exit 1
fi

# entra nel chroot con una shell di login: cosi PATH e ambiente sono quelli di Kali
entra() {
    if command -v chroot >/dev/null 2>&1; then
        chroot "$D" /bin/sh -lc "$1"
    elif command -v bootkali >/dev/null 2>&1; then
        bootkali "$1"
    elif [ -x /data/local/bin/bootkali ]; then
        /data/local/bin/bootkali "$1"
    elif [ -x /system/bin/bootkali ]; then
        /system/bin/bootkali "$1"
    else
        echo "ERRORE: nel telefono non c'e chroot ne bootkali."
        echo "Apri il terminale NetHunter e lancia: nh-ai-serve start ; nhagent start"
        return 127
    fi
}

if [ -f "$D/root/usr/local/bin/nh-ai-serve" ]; then
    entra "nh-ai-serve start" && echo "modello: avviato" || echo "modello: non avviato (serve setup-local-model.sh)"
else
    echo "modello: nh-ai-serve non c'e, salto"
fi

entra "nhagent start" || exit 1

# aspetta che la pagina risponda (max 15 s)
i=0
while [ "$i" -lt 15 ]; do
    if entra "curl -s -m 2 http://127.0.0.1:8099/api/ping >/dev/null 2>&1"; then
        echo "pagina: attiva su http://127.0.0.1:8099"
        exit 0
    fi
    i=$((i + 1))
    sleep 1
done
echo "ERRORE: la pagina non risponde. Ultime righe del log:"
tail -n 15 "$D/root/tmp/nh-agent.log" 2>/dev/null || echo "(nessun log)"
exit 1
