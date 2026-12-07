# Kali NetHunter — kernel per Redmi Note 7 / 7S (lavender) su Android 17

<!-- English: Device-specific NetHunter kernel for the Xiaomi Redmi Note 7 (lavender, SDM660)
     built on crDroid 13.1 / Android 17. Adds mac80211, ath9k_htc, rtl8xxxu, mt7601u,
     USB gadget (HID/F_FS/ACM/serial), Bluetooth HCI and module support. -->

Kernel **Kali NetHunter** per lo Xiaomi Redmi Note 7 (codename `lavender`, Snapdragon 660),
compilato sulla base kernel della ROM **crDroid 13.1 (Android 17)**, con i driver che servono
per monitor mode, packet injection e attacchi HID da telefono.

> A nostra conoscenza è il primo kernel NetHunter pubblico per `lavender` su Android 17:
> non esisteva una base funzionante per questa combinazione ROM/kernel.

| | |
|---|---|
| Dispositivo | Xiaomi Redmi Note 7 / 7S — `lavender` (SDM660) |
| ROM di riferimento | crDroid 13.1, Android 17 — `crDroidAndroid-17.0-*-lavender-v13.1` |
| Base kernel | [`crdroidandroid/android_kernel_xiaomi_sdm660`](https://github.com/crdroidandroid/android_kernel_xiaomi_sdm660) branch `17.0` |
| Versione kernel | `4.19.325-cip135-st19-nethunter-by-drhacker-0.17.3` |
| Toolchain | AOSP `clang-r416183b` (clang 12.0.5) — quella dichiarata in `build.config.common` |
| Packaging | AnyKernel3 ([osm0sis](https://github.com/osm0sis/AnyKernel3)), `Image.gz-dtb` + 4 DTB |

## Cosa aggiunge rispetto al kernel della ROM

| Funzione | Config | Stato |
|---|---|---|
| mac80211 + cfg80211 + wext | `CONFIG_MAC80211` | ✅ |
| Atheros USB (AR9271, AR7010) — monitor **e** injection | `CONFIG_ATH9K_HTC` | ✅ |
| Realtek USB (RTL8188/8192CU/EU, 8723AU, 8821AU) | `CONFIG_RTL8XXXU` | ✅ (monitor, no injection) |
| MediaTek MT7601U | `CONFIG_MT7601U` | ✅ (monitor, no injection) |
| Gadget USB: HID, F_FS, ACM, seriale, NCM/ECM | `CONFIG_USB_CONFIGFS` + funzioni | ✅ |
| Bluetooth HCI (UART, H4, RFCOMM, HIDP) | `CONFIG_BT_HCIUART` | ✅ |
| Moduli caricabili (`insmod`/`modprobe`) | `CONFIG_MODULES` | ✅ |
| SysV IPC per il chroot | `CONFIG_SYSVIPC` | ✅ |

Il Wi-Fi **interno** (qcacld) resta quello della ROM: non fa monitor mode e non fa injection.
Per quello serve un adattatore USB OTG. Dettagli e procedura completa in
[`docs/GUIDA.md`](docs/GUIDA.md).

## Download

I due zip sono nelle [release](../../releases) di questo repo e su
`https://kernel-nethunter-lavender-77t4ww-preview.freebuff.site/`:

| File | Cosa è | sha256 |
|---|---|---|
| `kernel-lavender-nethunter-drhacker-r416.zip` | kernel NetHunter completo (unico zip pubblicato in release) | `4f0a11bec31db95d6e73c47d7a9cae13697d7554f45f30620974167a6b8c27ba` |

Verifica sempre l'hash dopo il download (`sha256sum -c SHA256SUMS`).

## Installazione in breve

1. backup di `boot` da recovery;
2. flash di `kernel-lavender-nethunter-drhacker-r416.zip` in recovery (OrangeFox, ultima versione stabile);
3. flash di **Magisk 31.1** **subito dopo** (serve per il chroot);
4. riavvio; verifica in *Impostazioni → Info telefono → Versione kernel*:
   deve contenere `nethunter-by-drhacker`;
5. app NetHunter + chroot Kali.

Procedura dettagliata, monitor mode e troubleshooting: [`docs/GUIDA.md`](docs/GUIDA.md).

## Contenuto del repo

```
configs/nethunter.config                       frammento di configurazione NetHunter
patches/0001-ath9k-htc-rename-conflicting-symbols.patch
patches/0002-banner-nethunter-by-drhacker.patch
anykernel/anykernel.sh                         script AnyKernel3 usato negli zip
scripts/build.sh                               build riproducibile (scarica sorgente + clang)
SHA256SUMS                                     hash degli zip pubblicati
docs/GUIDA.md                                  guida completa: flash, chroot, monitor mode
```

### Le due patch

**0001 — `ath9k_htc` rinominato.** Il kernel della ROM include sia `ath9k_htc` sia il driver
Wi-Fi Qualcomm `qca-wifi-host-cmn`, che esportano gli stessi simboli `htc_start`,
`htc_stop`, `htc_connect_service`. Con `CONFIG_ATH9K_HTC=y` il link fallisce con
`duplicate symbol`. La patch rinomina i simboli interni di ath9k in `ath9k_hst_*`
(non `ath9k_htc_*`, che collide con i callback mac80211).

**0002 — banner.** Una riga `pr_notice("nethunter by drhacker\n")` in `start_kernel()`,
visibile in `dmesg` subito dopo la riga del kernel.

## Compilare

```bash
git clone https://github.com/<utente>/kernel-lavender-nethunter.git
cd kernel-lavender-nethunter
./scripts/build.sh            # vanilla + nethunter, ~20 min su 4 core
```

Lo script scarica da solo la toolchain `clang-r416183b` dal repo AOSP e il sorgente del kernel
al commit `b684c466c`, applica le patch, compila `Image.gz-dtb` e impacchetta con AnyKernel3.

Dipendenze su Debian/Ubuntu:

```bash
sudo apt install build-essential bison flex bc libssl-dev libelf-dev python3 zip unzip curl git
```

> **Perché clang 12 e non l'ultimo.** Il kernel attiva `CONFIG_LTO_CLANG` e `CONFIG_CFI_CLANG`.
> Compilato con clang 22 l'immagine si avvia ma va in bootloop immediato, senza nessun messaggio:
> è successo con entrambe le varianti, anche quella senza NetHunter. Con `clang-r416183b`
> (quella del build ufficiale) boota. Se ricompili, non cambiare toolchain.

## Limiti noti

- Il Wi-Fi interno non supporta monitor mode né injection: serve un adattatore USB OTG.
- `rtl8xxxu` e `mt7601u` fanno monitor mode ma **non** injection: per `aireplay-ng --test`
  serve un Atheros AR9271 (o un RTL8812AU con driver esterno, non incluso).
- Il kernel è compilato con la versione `-nethunter-by-drhacker-0.17.3`: se sulla ROM
  esistessero moduli precompilati con la versione originale, non verrebbero caricati.
  Su questa ROM `CONFIG_MODULES` non è attivo, quindi non ci sono moduli esterni.
- CFI e LTO restano attivi come nell'originale: non disattivarli "per far bootare", è la
  toolchain che deve essere quella giusta.

## Stato dei test

Test effettuati su Redmi Note 7 (lavender) con crDroid 13.1 / Android 17:

- ✅ Boot del kernel (`uname` contiene `nethunter-by-drhacker-0.17.3`, banner `nethunter by drhacker` in `dmesg`).
- ✅ Flash da recovery **OrangeFox** (ultima versione stabile) + **Magisk 31.1**.
- ✅ App Kali NetHunter installata, chroot Kali full arm64 avviato.
- ✅ **Attacco Bluetooth** (non funzionava sulle versioni Android precedenti): ora funzionante.
- ⏳ Monitor mode / injection / attacchi HID: da testare nella prossima sessione.

> Per ora in release è pubblicato **solo lo zip da flashare**. Nei prossimi giorni verrà
> pubblicata la **release completa** (codice sorgente, patch, configurazione e build).

## Autore

Progetto realizzato da **Rocco DeGiacomo**.

- GitHub: `ingannicus@gmail.com`
- Repo: `lavender-nethunter-android17`

## Disclaimer legale

Questo progetto è pubblicato **esclusivamente per uso di studio, ricerca e test di
sicurezza su dispositivi e reti di proprietà dell'utente o per cui si possiede
autorizzazione scritta esplicita**. L'autore **non è in alcun modo responsabile** di
alcun danno, diretto o indiretto, a dispositivi, dati, garanzie, sistemi o terzi,
derivante dall'uso, dal flash o dalla modifica del kernel e degli strumenti qui
descritti. L'uso è a **proprio rischio e pericolo**; il flash di un kernel può
bloccare l'avvio del telefono: mantieni sempre un backup di `boot` e della ROM stock.

Monitor mode, packet injection e attacchi HID vanno eseguiti **solo** su reti e
dispositivi propri o con autorizzazione scritta. Qualsiasi uso non autorizzato è
responsabilità esclusiva dell'utente e può violare le leggi vigenti (in Italia:
artt. 615-ter, 617-quater c.p., d.lgs. 231/2001 e normativa GDPR ove applicabile).

Il software è fornito **"AS IS"**, senza garanzie di alcun tipo, esplicite o implicite,
inclusa l'idoneità a uno scopo particolare. L'autore declina ogni responsabilità per
perdita di dati, danni hardware, violazioni di policy o conseguenze legali.

## Crediti

- [`crdroidandroid/android_kernel_xiaomi_sdm660`](https://github.com/crdroidandroid/android_kernel_xiaomi_sdm660) — base kernel della ROM
- [Kali Linux / OffSec NetHunter](https://www.kali.org/docs/nethunter/) — progetto NetHunter
- [osm0sis/AnyKernel3](https://github.com/osm0sis/AnyKernel3) — packaging
- toolchain AOSP `clang-r416183b`

## Licenza

Il kernel Linux è distribuito sotto **GPL-2.0** (vedi [`LICENSE`](LICENSE)). Questo repo
contiene solo patch, configurazioni, script e il pacchetto AnyKernel3: il *corresponding
source* completo è il fork del kernel crDroid al commit indicato in `scripts/build.sh`,
con le patch di `patches/` applicate. Chi ridistribuisce gli zip deve mantenere disponibili
sorgente e patch.

## Avvertenza

Monitor mode, injection e attacchi HID vanno usati solo su reti e dispositivi tuoi o per cui
hai autorizzazione scritta. Il flash di un kernel può impedire l'avvio: tieni sempre un backup
di `boot`.
