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
| `apk/NH-AI-Master.apk` | telefono | app con 5 tasti: installa, avvia, apri pagina, stato, rimuovi |
| `llama-server` | chroot, porta 8080 | modello locale (llama.cpp, Qwen2.5 1.5B o 0.5B) |

Flusso: l'app copia l'agente nel chroot, avvia il modello e l'agente, poi apre la pagina
**dentro l'app** (WebView, non serve il browser).

## Installazione

### Con l'app (consigliata)

1. Copia `apk/NH-AI-Master.apk` sul telefono e installalo (serve il permesso
   "installa app sconosciute").
2. Apri l'app e tocca **1. Installa nel chroot**.
3. Tocca **2. Avvia modello e pagina**. La pagina si apre da sola.
4. Il modello serve solo per il testo: la pagina funziona anche senza, con i comandi rapidi.

Serve root. Magisk deve avere **Accesso superuser** su "App e ADB": se è su "Disattivato",
`su` risponde "Permission denied" e non mostra nessuna richiesta. Controlla anche che
l'app non sia nella DenyList.

### A mano, dal terminale NetHunter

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

## Ricompilare l'APK

```bash
JAVA_HOME=/percorso/jdk ANDROID_SDK=/percorso/sdk sh apk/build-apk.sh
```

Serve JDK 17, build-tools 34.0.0 e platforms;android-34. L'APK è firmato con una chiave di
prova: si aggiorna solo con la stessa chiave, non si pubblica su un negozio.
