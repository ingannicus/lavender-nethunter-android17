#!/bin/sh
# nhai-install.sh — installa NH-AI (drhacker AI) su un telefono NetHunter identico.
# Un comando solo, nel terminale NetHunter (icona #, gia root):
#   NH_AI_PROFILE=small sh /sdcard/Download/nhai-install.sh
# Profili: small (0,5B, 400 MB, veloce) oppure instruct (1,5B, 1 GB, piu bravo).
# Lascia stare NH_AI_PROFILE per il default (small).
set -eu

PROFILE="${NH_AI_PROFILE:-small}"
case "$PROFILE" in small|instruct|coder) ;; *) echo "Profilo sconosciuto: $PROFILE"; exit 1 ;; esac

echo "=== NH-AI drhacker: installazione completa (profilo: $PROFILE) ==="
[ "$(id -u)" = "0" ] || { echo "ERRORE: serve root. Usa il terminale NetHunter (icona #)."; exit 1; }
command -v curl >/dev/null 2>&1 || { echo "ERRORE: manca curl."; exit 1; }

echo ""
echo "[1/3] Modello e agente (20-60 minuti, tieni il telefono in carica)"
NH_AI_PROFILE="$PROFILE" sh -c 'curl -fsSL https://cdn.jsdelivr.net/gh/ingannicus/lavender-nethunter-android17@main/extras/nethunter-ai/kali-model.sh -o /tmp/km.sh && sh /tmp/km.sh'

echo ""
echo "[2/3] Modulo Magisk per l'avvio automatico al boot"
mkdir -p /data/adb/modules/nh-ai-auto
cat > /data/adb/modules/nh-ai-auto/module.prop <<'EOF'
id=nh-ai-auto
name=NH-AI Auto Start (drhacker)
version=v1.0
versionCode=1
author=drhacker
description=Avvia modello e agente NH-AI al boot del telefono.
EOF
cat > /data/adb/modules/nh-ai-auto/service.sh <<'EOF'
#!/system/bin/sh
LOG=/data/local/tmp/nh-ai-auto.log
exec >>"$LOG" 2>&1
echo "=== $(date 2>/dev/null || echo boot) NH-AI drhacker auto start ==="
i=0
while [ "$i" -lt 60 ]; do
    for c in /data/local/nhsystem/kali-*; do
        [ -d "$c/root" ] && { D="$c"; break 2; }
    done
    i=$((i + 1))
    sleep 2
done
if [ -z "$D" ]; then
    echo "ERRORE: nessun chroot Kali in /data/local/nhsystem"
    exit 0
fi
echo "chroot: $D"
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
        echo "ERRORE: niente chroot/bootkali"
        return 127
    fi
}
if [ -f "$D/root/usr/local/bin/nh-ai-serve" ]; then
    entra "nh-ai-serve start" && echo "modello: avviato" || echo "modello: non avviato"
else
    echo "modello: nh-ai-serve assente, salto"
fi
entra "nhagent start" && echo "agente: avviato" || echo "ERRORE: agente non avviato"
i=0
while [ "$i" -lt 20 ]; do
    if entra "curl -s -m 2 http://127.0.0.1:8099/api/ping >/dev/null 2>&1"; then
        echo "pagina: attiva su http://127.0.0.1:8099"
        exit 0
    fi
    i=$((i + 1))
    sleep 1
done
echo "ERRORE: la pagina non risponde. Log:"
tail -n 15 "$D/root/tmp/nh-agent.log" 2>/dev/null || echo "(nessun log)"
exit 0
EOF
chmod 755 /data/adb/modules/nh-ai-auto/service.sh
echo "Modulo creato."

echo ""
echo "[3/3] App Android (APK)"
echo "L'APK non e nel repo. Copia il file NH-AI-Master.apk sul telefono in /sdcard/Download/"
echo "e poi, nel terminale NetHunter:"
echo "  pm install -r /sdcard/Download/NH-AI-Master.apk"
echo ""
echo "Fatto. Riavvia il telefono: al boot parte tutto da solo."
echo "Poi apri l'app 'drhacker AI' -> 'Apri la pagina'."