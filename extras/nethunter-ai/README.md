# AI Master — assistente di pentest locale per NetHunter

Assistente che guida il pentest dentro il chroot Kali NetHunter e **esegue** i comandi che
tu approvi. Nessun dato esce dal telefono: il modello gira sul telefono e l'agente ascolta
solo su `127.0.0.1`.

Non tocca il kernel: tutto vive nel chroot `/data/local/nhsystem/kali-*`. Si rimuove con
`--remove`, senza formattare.

## Com'e fatto

| Pezzo | Dove | Cosa fa |
|---|---|---|
| `nhai-agent.py` | chroot, `/usr/local/bin` | pagina web locale (porta 8099) + `/api/ask` + `/api/run` |
| `nhagent` | chroot | avvia, ferma o controlla l'agente (`start`, `stop`, `status`) |
| `install-nhai.sh` | telefono | installa l'agente in tutti i chroot Kali |
| `nhai-install.sh` | telefono | installazione completa in un comando (modello + agente + modulo Magisk auto-start) |
| app `drhacker AI` | telefono | tasti: copia comando, installa, scegli AI, avvia, apri pagina, stato — firmata `CN=drhacker` |
| `llama-server` | chroot, porta 8080 | modello locale (llama.cpp, Qwen2.5 1.5B o 0.5B) |

Flusso: l'app copia l'agente nel chroot, avvia il modello e l'agente, poi apre la pagina
**dentro l'app** (WebView, non serve il browser).

## Installazione

### Con l'app

> L'app Android (`NH-AI-Master.apk`) è ancora in prova e **non è pubblicata**: non è stata
> installata su un telefono vero. Non è in questo repo e non è allegata alle release.
> Finché non funziona, usa l'installazione da terminale, qui sotto.

Quando ci sarà: copi l'APK sul telefono, dai il permesso "installa app sconosciute" e tocchi
**1. Installa nel chroot**, poi **2. Avvia modello e pagina**. La pagina si apre dentro l'app.
Il modello serve solo per il testo: la pagina funziona anche senza, con i comandi rapidi.

Serve root. Da **Magisk 31.1 la richiesta di root non compare più**: il permesso si dà prima,
a mano. Apri Magisk → scheda **Superuser** (barra in basso) → **+** (*Concedi Superuser*) →
metti la spunta all'app. Per `su` da `adb shell` o dal terminale, concedi la voce **Shell**.
Con Magisk 30.7 o precedente invece: Impostazioni → **Accesso superuser** → *App e ADB*.
In tutti i casi l'app non deve essere nella **DenyList** (Impostazioni → *Configure DenyList*).

### Il modo più breve: un comando solo

Apri il **terminale NetHunter** (icona `#`, è già root) e incolla questa riga:

```bash
curl -fsSL -o /tmp/k.sh https://raw.githubusercontent.com/ingannicus/lavender-nethunter-android17/main/extras/nethunter-ai/kali-setup.sh && sh /tmp/k.sh || echo "download fallito: controlla la rete"
```

`kali-setup.sh` è autocontenuto: scrive `nhai-agent.py` e il comando `nhagent` in
`/usr/local/bin`, controlla il file e avvia la pagina. Non devi salvare niente sul telefono.
Alla fine apri `http://127.0.0.1:8099` nel browser.

### Il modello locale (serve per il testo libero)

La pagina funziona anche senza modello (comandi rapidi). Per l'AI serve `llama.cpp` e un
modello sul telefono. Una riga, nel terminale NetHunter:

```bash
curl -fsSL -o /tmp/k.sh https://raw.githubusercontent.com/ingannicus/lavender-nethunter-android17/main/extras/nethunter-ai/kali-model.sh && sh /tmp/k.sh || echo "download fallito: controlla la rete"
```

Installa `nh-ai-serve` e `setup-local-model.sh`, mette le dipendenze, compila `llama-server`,
scarica il modello e lo avvia su `127.0.0.1:8080`. Profilo predefinito: **small**
(Qwen2.5 0,5B, circa 400 MB), per telefoni da 3 GB di RAM. Per il modello da 1,5B (circa 1 GB)
usa `NH_AI_PROFILE=instruct` davanti a `sh`.

Tempi: la compilazione su SDM660 va da 20 a 60 minuti. Serve almeno 3 GB liberi in `/opt`.
Se il modello non risponde (`errno 111`), non è avviato: `nh-ai-serve start`, poi
`nh-ai-serve status`.

### A mano, dal terminale NetHunter (modo sicuro)

```bash
su -c "sh /sdcard/Download/install-nhai.sh"   # installa nei chroot
su -c "sh /sdcard/Download/start.sh"          # avvia modello + agente
```

Oppure, già dentro il chroot Kali:

```bash
nhagent start      # pagina su http://127.0.0.1:8099
nhagent status
nhagent stop
```

Rimozione: `sh install-nhai.sh --remove`.

## Sicurezza: l'AI non esegue nulla da sola

- La risposta del modello diventa un **piano**: una casella e un tasto **Esegui** per ogni
  comando. Niente parte da solo.
- Filtro sui comandi: solo programmi in elenco (`nmap`, `iw`, `aireplay-ng`, `curl`, `ping`,
  `ls`, `cat`…). Sono vietati `;` `|` `&&` `>` `<` `$(`, gli apici inversi e i ritorni a capo.
- Programmi fuori elenco sono rifiutati (per esempio `rm`).
- L'agente ascolta solo su `127.0.0.1:8099`: non è raggiungibile dalla rete.
- Il modello ascolta solo su `127.0.0.1:8080`.

## Stato della verifica

Verificato in una macchina di test, con un modello finto:

- la pagina si apre e mostra il piano;
- `echo ciao` viene eseguito;
- `nmap 192.168.1.1 ; reboot` è bloccato: "carattere non ammesso: ;";
- `rm -rf /` è bloccato: "programma non in elenco: rm";
- `install-nhai.sh` installa in chroot finti arm64 e armhf, e `--remove` li pulisce;
- l'APK compila, è firmato (v1 + v2) e il `classes.dex` è valido.

**Non verificato su un telefono vero:** la pagina non è mai stata aperta su Android, `su` e
`chroot`/`bootkali` non sono stati provati sul dispositivo, e la velocità del modello non è
stata misurata. Se qualcosa non parte, l'app scrive il motivo (manca `chroot` o `bootkali`,
manca l'agente, manca `python3`, oppure le ultime righe di `/tmp/nh-agent.log`).

## Ricompilare l'APK (sorgenti non pubblicati)

I sorgenti dell'app e lo script di build **non sono in questo repo**: l'app è in prova e non
vogliamo pubblicare codice che non funziona ancora. L'APK esce dalla pipeline
`javac` → `d8` → `aapt2` → `zipalign` → `apksigner` (JDK 17, build-tools 34.0.0,
platforms;android-34) ed è firmato con una chiave di prova: si aggiorna solo con la stessa
chiave e non va su un negozio.
