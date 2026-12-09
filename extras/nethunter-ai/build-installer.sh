#!/bin/sh
# build-installer.sh — crea install-nhai.sh con nhai-agent.py dentro (base64).
set -eu
cd "$(dirname "$0")"
[ -f nhai-agent.py ] || { echo "manca nhai-agent.py" >&2; exit 1; }
[ -f install-nhai.sh.in ] || { echo "manca install-nhai.sh.in" >&2; exit 1; }
python3 - <<'PY'
import base64, pathlib
py = pathlib.Path("nhai-agent.py").read_bytes()
b64 = base64.b64encode(py).decode()
tpl = pathlib.Path("install-nhai.sh.in").read_text()
out = tpl.replace("__PAYLOAD__", b64)
pathlib.Path("install-nhai.sh").write_text(out)
print("install-nhai.sh: %d byte (payload %d byte)" % (len(out), len(py)))
PY
chmod 755 install-nhai.sh
sh -n install-nhai.sh && echo "sintassi ok"
