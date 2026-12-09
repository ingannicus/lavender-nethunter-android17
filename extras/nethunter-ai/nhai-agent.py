#!/usr/bin/env python3
# nhai-agent.py — NH-AI Master: assistente di pentest con pagina web locale.
# Gira dentro il chroot Kali di NetHunter. Ascolta solo su 127.0.0.1.
# Nessun dato esce dal telefono: parla solo con llama-server locale.
#
# Uso:  python3 nhai-agent.py        (oppure: nhagent start)
# Pagina: http://127.0.0.1:8099  (browser del telefono)

import json
import os
import re
import shlex
import shutil
import subprocess
import threading
import time
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

VERSION = "v1.0"

MODEL_URL = os.environ.get("NH_AI_URL", "http://127.0.0.1:8080")
MODEL = os.environ.get("NH_AI_MODEL", "local")
PORT = int(os.environ.get("NH_AGENT_PORT", "8099"))
BIND = os.environ.get("NH_AGENT_BIND", "127.0.0.1")
CMD_TIMEOUT = int(os.environ.get("NH_AGENT_TIMEOUT", "180"))
MAX_TOKENS = int(os.environ.get("NH_AGENT_TOKENS", "300"))
LOG_FILE = os.environ.get("NH_AGENT_LOG", "/root/nh-agent.log")
MAX_OUT = 8000

DEFAULT_ALLOW = (
    "nmap,masscan,whois,dig,host,nslookup,ping,traceroute,arp-scan,"
    "curl,wget,nikto,whatweb,gobuster,ffuf,wafw00f,sslscan,openssl,"
    "enum4linux-ng,smbclient,smbmap,showmount,snmpwalk,sqlmap,hydra,"
    "iw,iwconfig,ip,ifconfig,nc,tcpdump,airmon-ng,airodump-ng,aireplay-ng,"
    "aircrack-ng,wifite,msfconsole,searchsploit,uname,id"
)
ALLOW = {x.strip() for x in os.environ.get("NH_AGENT_ALLOW", DEFAULT_ALLOW).split(",") if x.strip()}

BLOCK = [";", "&&", "||", "|", "&", "`", "$(", ">", "<", "\n", "\r"]

SYSTEM = """Sei drhacker AI, assistente di pentest di drhacker su Kali NetHunter (telefono Android).
Rispondi SOLO con un oggetto JSON, niente testo fuori dal JSON:
{"spiegazione": "1-3 frasi semplici in italiano", "comandi": ["comando"], "pericolo": "basso"}
Regole:
- Se la richiesta nomina un indirizzo IP o un nome host, metti quell'indirizzo dentro i comandi.
- Per le porte usa nmap -F <indirizzo>; con le versioni nmap -sV -F <indirizzo>.
- Non spiegare teoria e non correggere la richiesta: produci comandi utili.
- Massimo 3 comandi. Ogni comando e una sola riga, senza ; | && > < $( ) e senza pipe.
- Usa solo programmi Kali standard, con argomenti gia scritti dentro.
- Se manca un dato (IP, dominio, interfaccia), lascia "comandi": [] e chiedi il dato.
- Usa solo sistemi tuoi o con autorizzazione scritta.
- "pericolo" vale basso, medio o alto.
Esempi:
Richiesta: elenca le porte di 192.168.1.1
{"spiegazione":"Controllo le porte piu comuni di 192.168.1.1.","comandi":["nmap -F 192.168.1.1"],"pericolo":"basso"}
Richiesta: che servizi gira su 192.168.1.10
{"spiegazione":"Leggo le versioni dei servizi attivi su 192.168.1.10.","comandi":["nmap -sV -F 192.168.1.10"],"pericolo":"basso"}
Richiesta: trova il nome del dominio example.org
{"spiegazione":"Chiedo al DNS i record di example.org.","comandi":["dig example.org"],"pericolo":"basso"}"""

LOG = []
LOCK = threading.Lock()


def log(chi, testo):
    with LOCK:
        LOG.append({"t": time.time(), "chi": chi, "testo": testo})
        if len(LOG) > 200:
            del LOG[0]


def salva_log(testo):
    try:
        os.makedirs(os.path.dirname(LOG_FILE), exist_ok=True)
        with open(LOG_FILE, "a", encoding="utf-8") as f:
            f.write(testo.rstrip() + "\n")
    except OSError:
        pass


def chat_url():
    u = MODEL_URL.rstrip("/")
    if u.endswith("/chat/completions"):
        return u
    if u.endswith("/v1"):
        return u + "/chat/completions"
    return u + "/v1/chat/completions"


def chiedi_modello(messaggi):
    corpo = json.dumps({
        "model": MODEL,
        "messages": messaggi,
        "temperature": 0.1,
        "max_tokens": MAX_TOKENS,
        "stream": False,
    }).encode("utf-8")
    req = urllib.request.Request(chat_url(), data=corpo,
                                 headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=CMD_TIMEOUT) as r:
        dati = json.loads(r.read().decode("utf-8", "replace"))
    return dati["choices"][0]["message"]["content"]


def verifica(cmd):
    """Restituisce (vero, "") se il comando si puo eseguire, altrimenti (falso, motivo)."""
    if not cmd or not cmd.strip():
        return False, "comando vuoto"
    if len(cmd) > 400:
        return False, "comando troppo lungo"
    for b in BLOCK:
        if b in cmd:
            return False, "carattere non ammesso: " + b
    try:
        parti = shlex.split(cmd)
    except ValueError:
        return False, "virgolette non chiuse"
    if not parti:
        return False, "comando vuoto"
    prog = os.path.basename(parti[0])
    if prog not in ALLOW:
        return False, "programma non in elenco: " + prog
    if shutil.which(prog) is None:
        return False, "programma non installato: " + prog
    return True, ""


def esegui(cmd):
    ok, motivo = verifica(cmd)
    if not ok:
        log("scartato", cmd + "  →  " + motivo)
        return {"cmd": cmd, "ok": False, "out": "SCARTATO: " + motivo, "sec": 0}
    t0 = time.time()
    try:
        p = subprocess.run(shlex.split(cmd), capture_output=True,
                           encoding="utf-8", errors="replace",
                           timeout=CMD_TIMEOUT)
        out = (p.stdout or "") + (p.stderr or "")
        out = out.strip()[:MAX_OUT] or "(nessun output)"
        esito = p.returncode == 0
    except subprocess.TimeoutExpired:
        out = "TEMPO SCADUTO dopo %d s" % CMD_TIMEOUT
        esito = False
    except OSError as e:
        out = "ERRORE: " + str(e)
        esito = False
    sec = round(time.time() - t0, 1)
    log("comando", "$ " + cmd)
    salva_log("$ %s\n%s\n" % (cmd, out))
    return {"cmd": cmd, "ok": esito, "out": out, "sec": sec}


IP_RE = re.compile(r"\b(?:\d{1,3}\.){3}\d{1,3}\b")
HOST_RE = re.compile(r"\b(?:[a-z0-9][a-z0-9-]*\.)+[a-z]{2,24}\b", re.I)


def primo_disponibile(candidati):
    """Il primo comando della lista che si puo eseguire su questo telefono."""
    for c in candidati:
        ok, _motivo = verifica(c)
        if ok:
            return c
    return ""


def piano_locale(testo):
    """Comandi costruiti dalla richiesta, per quando il modello non ne da."""
    testo = testo or ""
    m = IP_RE.search(testo)
    if m:
        t = m.group(0)
        c = primo_disponibile(["nmap -F " + t,
                               "nc -zv -w 2 " + t + " 1-1024",
                               "curl -sS -m 3 http://" + t])
        if c:
            return ([c], "Controllo le porte piu comuni di %s." % t)
    m = HOST_RE.search(testo)
    if m:
        h = m.group(0)
        c = primo_disponibile(["dig " + h, "host " + h, "nslookup " + h])
        if c:
            return ([c], "Chiedo al DNS i record di %s." % h)
    return [], ""


def leggi_risposta(raw):
    """Estrae spiegazione e comandi dalla risposta del modello."""
    testo = (raw or "").strip()
    spiegazione, comandi, pericolo = testo, [], "basso"
    m = re.search(r"\{.*\}", testo, re.S)
    if m:
        try:
            o = json.loads(m.group(0))
            if isinstance(o, dict):
                spiegazione = str(o.get("spiegazione") or o.get("spiegazione") or "").strip() or testo
                pericolo = str(o.get("pericolo") or "basso").lower()
                c = o.get("comandi") or []
                if isinstance(c, str):
                    c = [c]
                comandi = [str(x).strip() for x in c if str(x).strip()]
        except ValueError:
            pass
    if not comandi:
        for blocco in re.findall(r"```(?:bash|sh)?\n(.*?)```", testo, re.S):
            for riga in blocco.splitlines():
                riga = riga.strip()
                if riga and not riga.startswith("#"):
                    comandi.append(riga)
    buoni, scartati = [], []
    for c in comandi[:3]:
        ok, motivo = verifica(c)
        if ok:
            if c not in buoni:
                buoni.append(c)
        else:
            scartati.append({"cmd": c, "motivo": motivo})
    return spiegazione, buoni, scartati, pericolo


def info_rete():
    out = []
    for c in (["ip", "-4", "-o", "addr", "show"], ["ip", "-4", "route"]):
        try:
            p = subprocess.run(c, capture_output=True, encoding="utf-8",
                               errors="replace", timeout=10)
            out.append((p.stdout or "").strip())
        except (OSError, subprocess.TimeoutExpired):
            pass
    return "\n".join(x for x in out if x)


HTML = """<!DOCTYPE html>
<html lang="it"><head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>drhacker AI</title>
<style>
:root{--bg:#0e1116;--fg:#e6edf3;--dim:#8b98a5;--card:#161b22;--line:#26303a;--ok:#3fb950;--bad:#f85149;--acc:#2f81f7}
*{box-sizing:border-box}
body{margin:0;padding:14px;background:var(--bg);color:var(--fg);font:17px/1.5 -apple-system,Roboto,sans-serif}
h1{font-size:20px;margin:0 0 4px}
.sub{color:var(--dim);font-size:14px;margin-bottom:14px}
.card{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:12px;margin-bottom:12px}
textarea{width:100%;min-height:76px;background:#0b0f14;color:var(--fg);border:1px solid var(--line);border-radius:10px;padding:10px;font:16px/1.4 inherit;resize:vertical}
button{font:16px inherit;padding:12px 14px;border-radius:10px;border:1px solid var(--line);background:#1d2530;color:var(--fg);margin:6px 6px 0 0}
button.p{background:var(--acc);border-color:var(--acc);color:#fff;font-weight:600}
button.g{background:#1f6feb22;border-color:#1f6feb66}
button:active{transform:scale(.98)}
.row{display:flex;flex-wrap:wrap;gap:6px}
.cmd{display:flex;gap:8px;align-items:flex-start;margin:8px 0;padding:8px;background:#0b0f14;border:1px solid var(--line);border-radius:8px}
.cmd code{flex:1;font-size:15px;word-break:break-all;color:#7ee787}
.cmd input{width:22px;height:22px;margin-top:2px}
pre{white-space:pre-wrap;word-break:break-word;background:#0b0f14;border:1px solid var(--line);border-radius:8px;padding:10px;font-size:14px;max-height:340px;overflow:auto;margin:6px 0}
.tag{font-size:12px;color:var(--dim);text-transform:uppercase;letter-spacing:.04em}
.ok{color:var(--ok)}.bad{color:var(--bad)}.dim{color:var(--dim)}
#sp{font-size:16px;margin:6px 0 10px}
</style></head><body>
<h1>drhacker AI</h1>
<div class="sub">Assistente di pentest di drhacker · tutto sul telefono</div>

<div class="card">
  <div class="tag">Cosa devo fare</div>
  <textarea id="q" placeholder="Esempio: scansiona le porte del router 192.168.1.1"></textarea>
  <div class="row">
    <button class="p" onclick="pianifica()">Chiedi il piano</button>
    <button onclick="azzera()">Azzera</button>
  </div>
</div>

<div class="card">
  <div class="tag">Scorciatoie senza AI</div>
  <div class="row">
    <button class="g" onclick="rete()">La mia rete</button>
    <button class="g" onclick="rapido('nmap -sn ', 'rete locale, esempio 192.168.1.0/24')">Host attivi</button>
    <button class="g" onclick="rapido('nmap -sV -T4 --top-ports 100 ', 'IP del bersaglio')">Porte</button>
    <button class="g" onclick="rapido('whois ', 'dominio, esempio example.com')">WHOIS</button>
    <button class="g" onclick="rapido('whatweb -a 3 http://', 'sito, esempio 192.168.1.10')">Sito</button>
  </div>
</div>

<div class="card">
  <div class="tag">Piano</div>
  <div id="sp" class="dim">Nessun piano. Scrivi cosa devi fare e tocca "Chiedi il piano".</div>
  <div id="cmds"></div>
  <div class="row" id="runrow" style="display:none">
    <button class="p" onclick="eseguiPiano()">Esegui i comandi scelti</button>
  </div>
</div>

<div class="card">
  <div class="tag">Risultato</div>
  <div id="out" class="dim">Vuoto.</div>
</div>

<script>
function el(id){return document.getElementById(id)}
function txt(t){var d=document.createElement('div');d.textContent=t;return d}
async function post(u,b){var r=await fetch(u,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(b||{})});return r.json()}
function stato(msg,bad){var d=el('sp');d.textContent=msg;d.className=bad?'bad':'dim'}
function mostraOut(r){
  var box=el('out');box.className='';box.innerHTML='';
  var h=document.createElement('div');h.className='tag';h.textContent=r.cmd+'  ·  '+(r.ok?'ok':'errore')+'  ·  '+r.sec+' s';box.appendChild(h);
  var p=document.createElement('pre');p.textContent=r.out;box.appendChild(p);
}
async function pianifica(){
  var q=el('q').value.trim();
  if(!q){stato('Scrivi prima cosa devi fare.',true);return}
  stato('Il modello sta pensando… può servire un minuto.');
  el('cmds').innerHTML='';el('runrow').style.display='none';
  var r=await post('/api/ask',{testo:q});
  if(r.errore){stato(r.errore,true);return}
  el('sp').className='';el('sp').textContent=r.spiegazione+'  (pericolo: '+r.pericolo+')';
  if(r.scartati&&r.scartati.length){
    var s=document.createElement('div');s.className='tag bad';
    s.textContent='Scartati: '+r.scartati.map(function(x){return x.cmd+' ('+x.motivo+')'}).join(' · ');
    el('cmds').appendChild(s);
  }
  r.comandi.forEach(function(c,i){
    var d=document.createElement('label');d.className='cmd';
    var cb=document.createElement('input');cb.type='checkbox';cb.checked=true;cb.value=c;cb.dataset.i=i;
    var code=document.createElement('code');code.textContent=c;
    d.appendChild(cb);d.appendChild(code);el('cmds').appendChild(d);
  });
  if(r.comandi.length)el('runrow').style.display='block';
}
async function eseguiPiano(){
  var cbs=el('cmds').querySelectorAll('input:checked');
  var lista=Array.prototype.map.call(cbs,function(x){return x.value});
  if(!lista.length){stato('Nessun comando selezionato.',true);return}
  el('out').className='';el('out').textContent='Esecuzione…';
  var r=await post('/api/run',{comandi:lista});
  var box=el('out');box.innerHTML='';
  r.risultati.forEach(function(x){mostraOut(x)});
}
async function rapido(prefisso,cosa){
  var v=prompt(cosa);
  if(!v)return;
  var cmd=prefisso+v;
  el('out').className='';el('out').textContent='Esecuzione…';
  var r=await post('/api/run',{comandi:[cmd]});
  var box=el('out');box.innerHTML='';r.risultati.forEach(function(x){mostraOut(x)});
}
async function rete(){
  var r=await post('/api/info',{});
  var box=el('out');box.className='';box.innerHTML='';
  var p=document.createElement('pre');p.textContent=r.rete||'(nessun dato)';box.appendChild(p);
}
async function azzera(){
  await post('/api/reset',{});
  el('q').value='';el('cmds').innerHTML='';el('runrow').style.display='none';
  el('out').className='dim';el('out').textContent='Vuoto.';
  stato('Nessun piano. Scrivi cosa devi fare e tocca "Chiedi il piano".');
}
</script></body></html>"""


class Handler(BaseHTTPRequestHandler):
    server_version = "nhai-agent/" + VERSION

    def log_message(self, *a):
        pass

    def _invia(self, codice, corpo, tipo):
        dati = corpo.encode("utf-8") if isinstance(corpo, str) else corpo
        self.send_response(codice)
        self.send_header("Content-Type", tipo)
        self.send_header("Content-Length", str(len(dati)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        try:
            self.wfile.write(dati)
        except BrokenPipeError:
            pass

    def _json(self, obj, codice=200):
        self._invia(codice, json.dumps(obj), "application/json; charset=utf-8")

    def _corpo(self):
        n = int(self.headers.get("Content-Length") or 0)
        if not n:
            return {}
        try:
            return json.loads(self.rfile.read(n).decode("utf-8", "replace"))
        except ValueError:
            return {}

    def do_GET(self):
        if self.path in ("/", "/index.html"):
            self._invia(200, HTML, "text/html; charset=utf-8")
        elif self.path == "/api/state":
            with LOCK:
                self._json({"log": LOG, "versione": VERSION})
        elif self.path == "/api/ping":
            self._json({"ok": True, "versione": VERSION})
        else:
            self._json({"errore": "pagina non trovata"}, 404)

    def do_POST(self):
        b = self._corpo()
        if self.path == "/api/ask":
            testo = str(b.get("testo") or "").strip()
            if not testo:
                self._json({"errore": "Richiesta vuota."})
                return
            log("tu", testo)
            try:
                raw = chiedi_modello([{"role": "system", "content": SYSTEM},
                                      {"role": "user", "content": testo}])
            except urllib.error.URLError as e:
                self._json({"errore": "Il modello non risponde (" + str(getattr(e, "reason", e)) +
                            "). Avvia: nh-ai-serve start"})
                return
            except Exception as e:  # noqa: BLE001
                self._json({"errore": "Errore del modello: " + str(e)})
                return
            sp, comandi, scartati, pericolo = leggi_risposta(raw)
            if not comandi:
                # il modello piccolo spesso risponde a parole: provo una regola locale
                loc, sp_loc = piano_locale(testo)
                for c in loc:
                    ok, _motivo = verifica(c)
                    if ok:
                        comandi.append(c)
                if comandi:
                    sp = sp_loc + " Piano dalla regola locale, non dal modello."
            log("ai", sp)
            self._json({"spiegazione": sp, "comandi": comandi,
                        "scartati": scartati, "pericolo": pericolo})
        elif self.path == "/api/run":
            lista = b.get("comandi") or []
            if not isinstance(lista, list):
                self._json({"errore": "Formato non valido."})
                return
            self._json({"risultati": [esegui(str(c)) for c in lista[:3]]})
        elif self.path == "/api/info":
            self._json({"rete": info_rete()})
        elif self.path == "/api/reset":
            with LOCK:
                LOG.clear()
            self._json({"ok": True})
        else:
            self._json({"errore": "rotta sconosciuta"}, 404)


def main():
    srv = ThreadingHTTPServer((BIND, PORT), Handler)
    print("drhacker AI %s su http://%s:%d" % (VERSION, BIND, PORT))
    print("Modello: %s" % chat_url())
    print("Programmi ammessi: %d" % len(ALLOW))
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        print("\nfermo")
        srv.shutdown()


if __name__ == "__main__":
    main()
