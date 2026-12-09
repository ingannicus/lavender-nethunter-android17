# Kernel NetHunter Android 17 per Xiaomi Redmi Note 7 (lavender)

**Kernel Kali NetHunter per Android 17** — Xiaomi Redmi Note 7 / 7S (`lavender`, SDM660),
basato sul kernel di **crDroid 13.1 / Android 17**. Aggiunge mac80211, `ath9k_htc`
(monitor mode **e** packet injection), `rtl8xxxu`, `mt7601u`, gadget USB (HID/F_FS/ACM/seriale),
Bluetooth HCI e supporto moduli.

> **A nostra conoscenza è il primo kernel NetHunter per `lavender` su Android 17.**
> La lista ufficiale Kali NetHunter (aggiornata al 16 ottobre 2026) si ferma ad Android 16:
> per `lavender` esistevano kernel NetHunter solo su Android precedenti. Dettagli e fonti
> nella sezione [Verifica del primato](#verifica-del-primato).

## Novità v1.0.1 (kernel 0.17.4)

- **Corretto un kernel panic con CFI e WEXT.** `net/wireless/wext-compat.c` registrava gli
  handler compat con un cast `(iw_handler)` su funzioni con firma diversa: con
  `CONFIG_CFI_CLANG=y` + `CONFIG_CFG80211_WEXT=y` la prima ioctl WEXT (`aireplay-ng`,
  `iwconfig`, `airmon-ng`) produceva
  `Kernel panic - not syncing: CFI failure (target: cfg80211_wext_giwmode.cfi_jt)`.
  La patch `0003` registra wrapper con la firma esatta di `iw_handler`. Segnalazione e
  patch di [_pirat3](https://github.com/thingsmart), testate da lui su Android 17.
- **Bluetooth con dongle USB**: aggiunti `CONFIG_BT_HCIBTUSB`, `_BCM`, `_RTL`.
- **Firmware AR9271 incorporato nel kernel** (`CONFIG_EXTRA_FIRMWARE`): l'adattatore parte
  anche se la ROM non ha `htc_9271-1.4.0.fw` in `/vendor/firmware/`.
- **`CONFIG_IP_NF_TARGET_TTL`** attivo (tethering/MITM).
- Versione kernel: `0.17.4`. Il kernel v1.0.0 (0.17.3) **non** va usato per injection.

| | |
|---|---|
| Dispositivo | Xiaomi Redmi Note 7 / 7S — `lavender` (SDM660) |
| ROM di riferimento | crDroid 13.1, Android 17 — `crDroidAndroid-17.0-*-lavender-v13.1` |
| Base kernel | [`crdroidandroid/android_kernel_xiaomi_sdm660`](https://github.com/crdroidandroid/android_kernel_xiaomi_sdm660) branch `17.0`, commit `b684c466c` |
| Versione kernel | `4.19.325-cip135-st19-nethunter-by-drhacker-0.17.4` |
| Banner | `nethunter by drhacker` (visibile in `dmesg` e in *Versione kernel*) |
| Toolchain | AOSP `clang-r416183b` (clang 12.0.5) |
| Packaging | AnyKernel3 ([osm0sis](https://github.com/osm0sis/AnyKernel3)), `Image.gz-dtb` + 4 DTB |
| Recovery testata | OrangeFox, ultima versione stabile |
| Root | Magisk 31.1 |

## Assistente AI locale (extra)

In [`extras/nethunter-ai/`](extras/nethunter-ai/) c'è **AI Master**: un'assistente che guida
il pentest dentro il chroot Kali e esegue i comandi che approvi, con un'app Android (ancora
in prova, non pubblicata) per installarla e avviarla dal telefono. Il modello gira sul telefono e
l'agente ascolta solo su `127.0.0.1`: nessun dato esce dal dispositivo. Non tocca il kernel e
si rimuove senza formattare. Dettagli e limiti nel [README dell'extra](extras/nethunter-ai/README.md).

## Verifica del primato

La frase è volutamente limitata a "a nostra conoscenza", perché nessuno può escludere che
esista una build privata non pubblicata. La verifica fatta:

- **Lista ufficiale dei kernel NetHunter** — [nethunter.kali.org/kernels.html](https://nethunter.kali.org/kernels.html)
  e [android-versions.html](https://nethunter.kali.org/android-versions.html): 275 kernel,
  14 versioni di Android, **la più recente è Android 16** (tabella generata il 16 ottobre 2026).
  Android 17 **non è presente**.
- **`lavender` nella lista ufficiale**: non c'è. Per questo dispositivo esisteva un kernel
  NetHunter di terze parti (Team420, base kernel 4.4.241) pensato per Android precedenti,
  non per Android 17.
- **Ricerca pubblica** (GitHub/GitLab/web) di "NetHunter Android 17": nessun kernel pubblico
  per Android 17, tantomeno per `lavender`.

Quindi: primo kernel NetHunter **pubblicato** per `lavender` su Android 17, a nostra
conoscenza. Se qualcuno ne conosce un altro, apra una issue: aggiorniamo la frase.

## Storia del progetto

Il progetto è nato **anni fa, quasi per gioco**, dalla curiosità di sperimentare il
penetration testing su dispositivi mobili invece che su un PC. All'epoca si trattava di
capire se un telefono Android potesse davvero diventare uno strumento di test di sicurezza
portatile: kernel, monitor mode, adattatori USB, chroot.

Da quella sperimentazione amatoriale è nata una **guida divulgativa pubblicata da
Syskrack Lab** — associazione di promozione sociale e fablab in Basilicata — con l'obiettivo
di diffondere la conoscenza e rendere riproducibile l'installazione di Kali NetHunter su
Android: [Guida all'installazione di Kali NetHunter su Android](https://syskracklab.cc/guida-all-installazione-di-kali-nethunter-su-android/).

Negli anni il telefono di riferimento è rimasto il Redmi Note 7 (`lavender`). Nel 2026,
con l'arrivo di Android 17 su crDroid 13.1, il kernel della ROM non era più compatibile con
i driver NetHunter e non esisteva una base pubblica funzionante. Da qui la decisione di
ricostruire il kernel da zero tenendo la stessa base della ROM.

Cronologia sintetica:

| Anno | Cosa |
|---|---|
| ~2016–2019 | prime sperimentazioni su Android, quasi per gioco |
| 2020 | pubblicazione della guida divulgativa Syskrack Lab |
| 2026 | Android 17 su `lavender`: il kernel della ROM non ha i driver NetHunter |
| 2026 | ricostruzione del kernel, patch, build e test sul dispositivo |

La cronologia tecnica completa (bootloop, toolchain, conflitti di simboli, build) è in
[`docs/STORIA.md`](docs/STORIA.md).

## Come siamo arrivati al risultato

1. **Base identica alla ROM.** Sorgente `crdroidandroid/android_kernel_xiaomi_sdm660`
   branch `17.0`, commit `b684c466c`; defconfig `vendor/xiaomi/sdm660_defconfig` +
   `vendor/xiaomi/lavender.config`, così la versione kernel resta coerente con la ROM.
2. **Primo ostacolo: bootloop immediato.** Le prime due build (una senza NetHunter, una con
   NetHunter) si avviavano e morivano subito, senza messaggi. La causa era la toolchain:
   il kernel attiva `CONFIG_LTO_CLANG` e `CONFIG_CFI_CLANG`, e con clang 22 l'immagine non
   regge. La soluzione è stata usare `clang-r416183b` (clang 12.0.5), la stessa dichiarata
   in `build.config.common`.
3. **Secondo ostacolo: simboli duplicati.** Abilitando `CONFIG_ATH9K_HTC=y`, il link falliva
   perché `ath9k_htc` e il driver Wi-Fi Qualcomm `qca-wifi-host-cmn` esportano gli stessi
   simboli `htc_start`, `htc_stop`, `htc_connect_service`. I simboli interni di ath9k sono
   stati rinominati in `ath9k_hst_*`.
4. **Banner.** Una riga `pr_notice("nethunter by drhacker\n")` in `start_kernel()`, subito
   dopo la riga del kernel: compare in `dmesg` e rende riconoscibile la build.
5. **Packaging.** `Image.gz-dtb` con 4 DTB accodati, impacchettato con AnyKernel3
   (`do.systemless=1`). I DTB sono risultati **byte-identici** alla build vanilla
   (1.540.402 B, stesso sha256): nessuna modifica hardware non voluta.
6. **Verifica della build.** Controllo delle stringhe nell'immagine (`nethunter by drhacker`,
   `ath9k_htc`, `rtl8xxxu`, `mt7601u`, `g_serial`) e della versione kernel.
7. **Test sul dispositivo.** Flash da OrangeFox, Magisk 31.1, app NetHunter 2026.2, chroot
   Kali full arm64. Boot confermato, versione kernel corretta, **attacco Bluetooth
   funzionante** (sulle versioni Android precedenti non funzionava).
8. **Da testare.** Monitor mode, injection e attacchi HID con adattatore AR9271.

## Cosa aggiunge rispetto al kernel della ROM

| Funzione | Config | Stato |
|---|---|---|
| mac80211 + cfg80211 + wext | `CONFIG_MAC80211` | ✅ |
| Atheros USB (AR9271, AR7010) — monitor **e** injection | `CONFIG_ATH9K_HTC` | ✅ |
| Realtek USB (RTL8188/8192CU/EU, 8723AU, 8821AU) | `CONFIG_RTL8XXXU` | ✅ (monitor, no injection) |
| MediaTek MT7601U | `CONFIG_MT7601U` | ✅ (monitor, no injection) |
| Gadget USB: HID, F_FS, ACM, seriale, NCM/ECM | `CONFIG_USB_CONFIGFS` + funzioni | ✅ |
| Bluetooth HCI (UART, H4, RFCOMM, HIDP) | `CONFIG_BT_HCIUART` | ✅ |
| Bluetooth USB (dongle → `hci0`) | `CONFIG_BT_HCIBTUSB` (+ `_BCM`, `_RTL`) | ✅ |
| Firmware AR9271 incorporato nel kernel | `CONFIG_EXTRA_FIRMWARE` | ✅ |
| TTL target (tethering/MITM) | `CONFIG_IP_NF_TARGET_TTL` | ✅ |
| Moduli caricabili (`insmod`/`modprobe`) | `CONFIG_MODULES` | ✅ |
| SysV IPC per il chroot | `CONFIG_SYSVIPC` | ✅ |

Il Wi-Fi **interno** (qcacld) resta quello della ROM: non fa monitor mode e non fa injection.
Per quello serve un adattatore USB OTG. Dettagli e procedura completa in
[`docs/GUIDA.md`](docs/GUIDA.md).

## Download

I file sono nelle [release](../../releases) di questo repo:

| File | Cosa è | sha256 |
|---|---|---|
| `kernel-lavender-nethunter-drhacker-r416-v1.0.1.zip` | kernel NetHunter completo (0.17.4), da flashare | `adf7266ea4278f9ea58814643053d5f529007495109bd8f98d320a45655ef896` |
| `kernel-lavender-nethunter-r416-source-v1.0.1.tar.gz` | **sorgente completo (GPL-2.0)**: tree già patchato + patch + config + firmware + AnyKernel3 | `6dcc6b4fb46ad0c6954843e97316037c1235233b5f3c2ae9efae621ad79974c5` |

La release v1.0.0 (kernel 0.17.3) resta online per riferimento, ma **non va usata per
injection**: si riavvia alla prima ioctl WEXT. Usa la v1.0.1.

Verifica sempre l'hash dopo il download (`sha256sum -c SHA256SUMS`).

## Installazione in breve

1. backup di `boot` da recovery;
2. flash di `kernel-lavender-nethunter-drhacker-r416-v1.0.1.zip` in recovery (OrangeFox, ultima
   versione stabile);
3. flash di **Magisk 31.1** subito dopo (serve per il chroot);
4. riavvio; verifica in *Impostazioni → Info telefono → Versione kernel*: deve contenere
   `nethunter-by-drhacker`;
5. app NetHunter + chroot Kali.

Procedura dettagliata, monitor mode e troubleshooting: [`docs/GUIDA.md`](docs/GUIDA.md).
Se invece parti da un'altra ROM (installazione pulita con formattazione di Data):
[`docs/INSTALLAZIONE.md`](docs/INSTALLAZIONE.md), con hash della ROM, backup di EFS/Persist
e avviso FRP.

## Contenuto del repo

```
configs/nethunter.config                       frammento di configurazione NetHunter
patches/0001-ath9k-htc-rename-conflicting-symbols.patch
patches/0002-banner-nethunter-by-drhacker.patch
anykernel/anykernel.sh                         script AnyKernel3 usato negli zip
scripts/build.sh                               build riproducibile (scarica sorgente + clang)
scripts/publish.sh                             pubblicazione repo + release su GitHub
SHA256SUMS                                     hash degli zip pubblicati
RELEASE-v1.0.1.md                              note della release corrente (kernel 0.17.4)
RELEASE-v1.0.0.md                              note della prima release (kernel 0.17.3)
docs/INSTALLAZIONE.md                          installazione da zero: crDroid 13.1 + kernel, passo per passo
docs/GUIDA.md                                  guida completa: flash, chroot, monitor mode
docs/STORIA.md                                 cronologia tecnica del progetto
```

### Le tre patch

**0001 — `ath9k_htc` rinominato.** Il kernel della ROM include sia `ath9k_htc` sia il driver
Wi-Fi Qualcomm `qca-wifi-host-cmn`, che esportano gli stessi simboli `htc_start`,
`htc_stop`, `htc_connect_service`. Con `CONFIG_ATH9K_HTC=y` il link fallisce con
`duplicate symbol`. La patch rinomina i simboli interni di ath9k in `ath9k_hst_*`
(non `ath9k_htc_*`, che collide con i callback mac80211).

**0002 — banner.** Una riga `pr_notice("nethunter by drhacker\n")` in `start_kernel()`,
visibile in `dmesg` subito dopo la riga del kernel.

**0003 — WEXT e CFI.** I 32 handler in `cfg80211_handlers[]` venivano registrati con un cast
`(iw_handler)` su funzioni con prototipo diverso (`u32 *mode` invece di `union iwreq_data *`).
Con `CONFIG_CFI_CLANG=y` ogni chiamata via WEXT è un type mismatch: panico immediato
(`CFI failure`, riavvio) con `aireplay-ng`, `iwconfig`, `airmon-ng`. La patch aggiunge
wrapper con la firma esatta di `iw_handler` che inoltrano la chiamata alla funzione
originale: comportamento identico, simboli esportati invariati. Senza questa patch il kernel
v1.0.0 (0.17.3) si riavvia alla prima ioctl WEXT.

## Compilare

```bash
git clone https://github.com/ingannicus/lavender-nethunter-android17.git
cd lavender-nethunter-android17
./scripts/build.sh            # vanilla + nethunter, ~20 min su 4 core
```

Lo script scarica la toolchain `clang-r416183b` dal repo AOSP e il sorgente del kernel al
commit `b684c466c`, applica le patch, compila `Image.gz-dtb` e impacchetta con AnyKernel3.

Dipendenze su Debian/Ubuntu:

```bash
sudo apt install build-essential bison flex bc libssl-dev libelf-dev python3 zip unzip curl git
```

> **Perché clang 12 e non l'ultimo.** Con clang 22 il kernel va in bootloop immediato, anche
> senza NetHunter. Non disattivare LTO/CFI "per farlo bootare": la toolchain deve essere
> quella giusta.

## Limiti noti

- Il Wi-Fi interno non supporta monitor mode né injection: serve un adattatore USB OTG.
- `rtl8xxxu` e `mt7601u` fanno monitor mode ma **non** injection: per `aireplay-ng --test`
  serve un Atheros AR9271 (o un RTL8812AU con driver esterno, non incluso).
- Il kernel è compilato con la versione `-nethunter-by-drhacker-0.17.4`: eventuali moduli
  precompilati con la versione originale non verrebbero caricati. Su questa ROM
  `CONFIG_MODULES` non è attivo, quindi non ci sono moduli esterni.
- Testato solo su crDroid 13.1 (Android 17) per `lavender`. **Non flashare su altri dispositivi.**

## Stato dei test

Test effettuati su Redmi Note 7 (lavender) con crDroid 13.1 / Android 17:

- ✅ Boot del kernel v1.0.0 (`uname` conteneva `nethunter-by-drhacker-0.17.3`, banner in `dmesg`).
- ⏳ Build v1.0.1 (`0.17.4`): non ancora flashata su dispositivo. Il boot è confermato sulla
  0.17.3; la 0.17.4 cambia solo CFI/WEXT, Bluetooth USB, firmware e TTL.
- ✅ Flash da recovery **OrangeFox** (ultima versione stabile) + **Magisk 31.1**.
- ✅ App Kali NetHunter installata, chroot Kali full arm64 avviato.
- ✅ **Attacco Bluetooth** (non funzionava sulle versioni Android precedenti): ora funzionante.
- ⏳ Monitor mode / injection / attacchi HID: da testare nella prossima sessione.

> In release ci sono lo zip da flashare **e l'archivio del sorgente completo**
> (`kernel-lavender-nethunter-r416-source.tar.gz`): il binario GPL è accompagnato dal
> *corresponding source*, come richiede la licenza — vedi
> [Conformità GPL-2.0](#conformità-gpl-20-sorgenti-e-ridistribuzione).

## Autore

Progetto realizzato da **Rocco Degiacomo**.

- GitHub: [`ingannicus`](https://github.com/ingannicus)
- Email: `ingannicus@gmail.com`
- Repo: [`lavender-nethunter-android17`](https://github.com/ingannicus/lavender-nethunter-android17)

## Disclaimer legale

Questo progetto ha finalità **esclusivamente divulgative, didattiche e di studio**. È
pensato per chi vuole capire come funziona un kernel Android e come si installa Kali
NetHunter su un dispositivo **proprio**, non per attività illecite.

- **Uso consentito:** test di sicurezza su dispositivi e reti **di proprietà dell'utente** o
  per cui esiste **autorizzazione scritta esplicita** del legittimo proprietario.
- **Uso vietato:** accesso non autorizzato a reti, dispositivi o sistemi altrui; intercettazione
  di comunicazioni; qualsiasi attività contraria alla legge.
- **Nessuna responsabilità:** l'autore **non è responsabile** di danni diretti o indiretti a
  dispositivi, dati, garanzie, sistemi o terzi derivanti dall'uso, dal flash o dalla modifica
  del kernel e degli strumenti descritti. L'uso è a **proprio rischio e pericolo**.
- **Flash:** può bloccare l'avvio del telefono. Tieni sempre un backup di `boot` e della ROM.
- **Software "AS IS":** nessuna garanzia di alcun tipo, esplicita o implicita, inclusa
  l'idoneità a uno scopo particolare.

In Italia, l'accesso abusivo a sistemi informatici e l'intercettazione di comunicazioni sono
reati (artt. 615-ter e 617-quater c.p.); si applicano inoltre il d.lgs. 231/2001 e il GDPR
ove pertinente. L'utente è l'unico responsabile dell'uso che fa di questi strumenti.

## Crediti

- [`crdroidandroid/android_kernel_xiaomi_sdm660`](https://github.com/crdroidandroid/android_kernel_xiaomi_sdm660) — base kernel della ROM
- [Kali Linux / OffSec NetHunter](https://www.kali.org/docs/nethunter/) — progetto NetHunter
- [osm0sis/AnyKernel3](https://github.com/osm0sis/AnyKernel3) — packaging
- [Syskrack Lab](https://syskracklab.cc/) — guida divulgativa da cui è partito il progetto
- toolchain AOSP `clang-r416183b`

## Conformità GPL-2.0 (sorgenti e ridistribuzione)

Il kernel Linux è **GPL-2.0** (`GPL-2.0 WITH Linux-syscall-note`, vedi [`LICENSE`](LICENSE);
il testo della licenza è anche dentro lo zip). Un binario GPL distribuito senza il
*corresponding source* non è conforme: per questo tutto ciò che serve a ricostruire
**esattamente** il kernel pubblicato è qui, in chiaro.

| Elemento | Dove |
|---|---|
| Sorgente di base (non modificato) | [`crdroidandroid/android_kernel_xiaomi_sdm660`](https://github.com/crdroidandroid/android_kernel_xiaomi_sdm660), branch `17.0`, commit `b684c466c` |
| Tutte le modifiche al kernel | [`patches/0001`](patches/0001-ath9k-htc-rename-conflicting-symbols.patch), [`patches/0002`](patches/0002-banner-nethunter-by-drhacker.patch), [`patches/0003`](patches/0003-cfg80211-cfi-clean-iw-handler-wrappers.patch) |
| Configurazione | `vendor/xiaomi/sdm660_defconfig` + `vendor/xiaomi/lavender.config` della ROM, più [`configs/nethunter.config`](configs/nethunter.config) |
| Toolchain | AOSP `clang-r416183b` (clang 12.0.5), `LLVM=1 LLVM_IAS=1` |
| Stringa di versione | `-nethunter-by-drhacker-0.17.4` (`LOCALVERSION`) |
| Procedura completa | [`scripts/build.sh`](scripts/build.sh) |
| **Archivio sorgente** (asset della release) | [`kernel-lavender-nethunter-r416-source-v1.0.1.tar.gz`](https://github.com/ingannicus/lavender-nethunter-android17/releases/download/v1.0.1/kernel-lavender-nethunter-r416-source-v1.0.1.tar.gz) — tree già patchato + `patches/`, `configs/`, `anykernel/`, `scripts/`, firmware, `PROVENANCE.txt` |

**Verifica fatta sul tree che ha prodotto lo zip.** `git diff --name-only` restituisce 8 file
(`ath9k/htc_drv_init.c`, `htc_drv_main.c`, `htc_drv_txrx.c`, `htc_hst.c`, `htc_hst.h`,
`wmi.c`, `init/main.c`, `net/wireless/wext-compat.c`) ed è esattamente l'elenco dei file
toccati dalle tre patch: non esiste alcuna modifica al kernel pubblicata solo come binario,
nessun driver proprietario, nessuna patch tenuta privata.

Ricostruzione manuale:

```bash
git clone -b 17.0 https://github.com/crdroidandroid/android_kernel_xiaomi_sdm660
git -C android_kernel_xiaomi_sdm660 checkout b684c466c
git -C android_kernel_xiaomi_sdm660 apply ~/lavender-nethunter-android17/patches/*.patch
# poi la defconfig della ROM + i frammenti in configs/, con clang-r416183b
```

In alternativa `./scripts/build.sh` fa tutto: scarica toolchain e sorgente, applica le patch,
compila `Image.gz-dtb` e impacchetta con AnyKernel3.

**Chi ridistribuisce lo zip** (forum, Telegram, sito) deve mantenere questo repo pubblico e
linkato: è così che la GPL viene rispettata. Se modifichi il kernel, aggiungi una patch
(`git diff > patches/0004-....patch`) e aggiorna questo elenco: mai distribuire una build con
modifiche non pubblicate.

> **Se pubblichi la release su XDA-Developers**, metti `[GPL]` nel titolo del thread e linka
> questa sezione insieme al sorgente: è la convenzione con cui XDA distingue le release
> conformi, e senza sorgenti completi un kernel compilato viene trattato come *warez*.
