# Pubblicazione su GitHub — istruzioni

Tutto qui dentro è già pronto per essere pubblicato: niente segreti, niente binari del kernel
nel repo (i 46 MB di zip vanno come **asset della release**, non come file committati).

## 0. Preparazione locale

```bash
cd repo-lavender-nethunter
git init -b main
git add .
git commit -m "NetHunter kernel for Redmi Note 7 (lavender) on Android 17"
```

Rinomina il repo come preferisci, ad esempio `lavender-nethunter-android17`.

## 1. Creazione repo + push

Con la CLI GitHub (`gh auth login` una volta sola):

```bash
gh repo create lavender-nethunter-android17 \
  --public \
  --description "Kali NetHunter kernel for Xiaomi Redmi Note 7 (lavender) on crDroid 13.1 / Android 17 — monitor mode + injection via USB adapters" \
  --source=. --remote=origin --push
```

Senza `gh`: crea il repo vuoto dal sito e poi

```bash
git remote add origin https://github.com/<utente>/lavender-nethunter-android17.git
git push -u origin main
```

## 1-bis. Modo automatico (token, senza login interattivo)

Se non vuoi fare `gh auth login` (serve un browser), usa uno script che fa tutto:
repo, push, description, topics e release con i due zip.

```bash
cd repo-lavender-nethunter
GITHUB_TOKEN=<token> ./scripts/publish.sh
```

Il token va creato su GitHub: *Settings → Developer settings → Personal access tokens*,
con scope **`repo`** se è un token classic, oppure con **Contents: read/write** e
**Administration: read/write** sul repository se è fine-grained (fine-grained richiede di
scegliere l'account come owner perché il repo non esiste ancora).

Opzioni: `REPO_NAME=... TAG=v1.0.0 VISIBILITY=private ./scripts/publish.sh`.

Lo script verifica prima gli hash dei due zip (`sha256sum -c SHA256SUMS`) e si ferma se non
corrispondono. **Il token non va mai scritto in un file del repo** (`.gitignore` non basta):
passalo solo come variabile d'ambiente per quel comando, poi revocalo dal sito.

## 2. Metadati del repo

Sul sito del repo — *Settings → General* (se usi `scripts/publish.sh` questi due punti sono
già fatti dallo script):

- **Description**: `Kali NetHunter kernel for Redmi Note 7 (lavender) on crDroid 13.1 / Android 17. mac80211 + ath9k_htc (monitor & injection), USBNet, HID, Bluetooth.`
- **Topics**: `kali-linux` `nethunter` `lavender` `redmi-note-7` `sdm660` `android17` `crdroid` `kernel` `monitor-mode` `wifi-injection` `penetration-testing`
- **Website**: l'URL della pagina di download
- Sezione *Releases → Latest* dopo il passo 3.

## 3. Release con i due zip

I file sono già pronti qui (fuori da questa cartella):

- `../rom/dist-vanilla-r416.zip` → rinominalo `kernel-lavender-vanilla-r416.zip`
- `../rom/dist-nethunter-r416.zip` → `kernel-lavender-nethunter-drhacker-r416.zip`

```bash
gh release create v1.0.0 \
  --title "v1.0.0 — primo kernel NetHunter per lavender su Android 17" \
  --notes-file RELEASE-v1.0.0.md \
  ./kernel-lavender-nethunter-drhacker-r416.zip \
  ./kernel-lavender-vanilla-r416.zip
```

Senza `gh`: *Releases → Draft a new release* → tag `v1.0.0`, incolla il contenuto di
`RELEASE-v1.0.0.md`, allega i due zip.

Gli hash attesi sono in `SHA256SUMS`, devono corrispondere a quelli scritti nella release.

## 4. Come citare il "primo"

Nel README e nella release puoi dire *"a nostra conoscenza il primo kernel NetHunter
pubblicato per `lavender` su Android 17"*. Evita l'affermazione assoluta senza quella formula:
la pagina delle immagini NetHunter ([nethunter.kali.org/images.html](https://nethunter.kali.org/images.html))
elenca molti dispositivi e viene aggiornata; dire "a nostra conoscenza" ti protegge e resta vero.

Se poi vuoi che compaia anche lì, la strada è aprire una PR ai
[build-scripts NetHunter](https://gitlab.com/kalilinux/nethunter/build-scripts) aggiungendo
`lavender` alla lista dei device: a quel punto il kernel diventa ufficiale e la guida può
essere linkata dalla documentazione Kali.

## 5. Conformità GPL (importante)

Il kernel è GPL-2.0. Distribuendo gli zip devi rendere disponibile il *corresponding source*.
Questo repo lo fa già così:

- `scripts/build.sh` indica **repo, branch e commit** esatti (`b684c466c`) del sorgente;
- `patches/` contiene tutte le modifiche fatte al kernel;
- `configs/` contiene la configurazione usata;
- `anykernel/` contiene il pacchetto AnyKernel3.

Nel README la sezione *Licenza* spiega questo meccanismo. Se modifichi il kernel oltre le due
patch, **genera una patch nuova** (`git diff > patches/0003-....patch`) e aggiorna il README:
mai distribuire zip con modifiche non pubblicate.

### 5-bis. Checklist per XDA

Se pubblichi il kernel su XDA-Developers, la regola del forum è esplicita: *materiali derivati
da GPL senza i sorgenti completi usati per compilare sono trattati come warez* (regole 6 e 9).
Cosa serve, e dove sta già:

- [x] **Kernel GPL-2.0** con testo della licenza nel repo e nello zip → `LICENSE`, incluso in
      `anykernel/` quindi dentro ogni zip generato.
- [x] **Sorgente di base identificabile** → repo crDroid, branch `17.0`, commit `b684c466c`
      (`scripts/build.sh`, README sezione *Conformità GPL-2.0*).
- [x] **Tutte le modifiche pubblicate** → `patches/` (2 patch, verificato che coprano l'intero
      `git diff` del tree di build).
- [x] **Configurazione e toolchain** → `configs/nethunter.config`, `clang-r416183b`.
- [x] **Build riproducibile** → `scripts/build.sh`.
- [x] **Tag `[GPL]` nel titolo del thread** + link ai sorgenti nel primo post.
- [x] **Archivio del sorgente come asset della release** (`kernel-lavender-nethunter-r416-source.tar.gz`,
      234.233.885 B, sha256 `52f2f1a363b33eaba2e16abb0de215f310f0862d4c9f40a691271bbd67689cf6`):
      tree già patchato + `patches/`, `configs/`, `anykernel/`, `scripts/` e `PROVENANCE.txt`.
      Allegato alla v1.0.0, quindi la release resta autosufficiente anche se il repo crDroid o
      il commit sparissero.

Regola pratica: se aggiorni il kernel, **rigenera l'archivio e ricaricalo nella stessa release**
dello zip nuovo. Un asset di sorgente vecchio accanto a un binario nuovo è una violazione GPL:
la corrispondenza tra i due si verifica confrontando `PROVENANCE.txt` (commit, patch, zip sha256)
con il tree da cui hai compilato.

## 6. Dopo la pubblicazione

- sostituisci i link `kernel-nethunter-lavender-77t4ww-preview.freebuff.site` nel README con
  quelli della release, se vuoi un solo punto di download;
- apri una *Issue* con template "Installazione" per raccogliere i report degli utenti
  (modello, ROM, adattatore, cosa boota e cosa no);
- aggiungi una CI solo se serve davvero: una build del kernel richiede ~15 GB e 20+ minuti,
  i runner GitHub gratuiti (14 GB) non bastano per il full build senza ridurre il sorgente.

## 7. Cosa NON mettere nel repo

- `.work/`, `out*/`, gli zip, `Image.gz-dtb`, toolchain (sono in `.gitignore`);
- chiavi, token, `local.properties`;
- il `boot.img` della ROM stock: contiene file proprietari del vendor e non è ridistribuibile.
