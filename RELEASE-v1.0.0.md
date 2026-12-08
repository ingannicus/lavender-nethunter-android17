# v1.0.0 — Kernel NetHunter Android 17 per Redmi Note 7 (lavender)

Kernel **Kali NetHunter per Android 17** su Xiaomi Redmi Note 7 / 7S (`lavender`, SDM660),
basato sul kernel di **crDroid 13.1 / Android 17**.

**A nostra conoscenza è il primo kernel NetHunter per `lavender` su Android 17.** Verifica:
la lista ufficiale Kali NetHunter (aggiornata al 16 ottobre 2026) si ferma ad Android 16 e
non include `lavender`; per questo dispositivo esistevano kernel NetHunter solo su Android
precedenti. Nessun kernel NetHunter per Android 17 è risultato pubblico nella ricerca.

## Download

| File | Dimensioni | sha256 |
|---|---|---|
| `kernel-lavender-nethunter-drhacker-r416.zip` | 23.092.837 B | `4f0a11bec31db95d6e73c47d7a9cae13697d7554f45f30620974167a6b8c27ba` |
| `kernel-lavender-nethunter-r416-source.tar.gz` | 234.233.885 B | `52f2f1a363b33eaba2e16abb0de215f310f0862d4c9f40a691271bbd67689cf6` |

Il primo è lo zip da flashare. Il secondo è il **sorgente completo** (GPL-2.0): non serve per
flashare, ma è ciò che rende la release conforme alla licenza.

Flash da recovery (**OrangeFox**, ultima versione stabile), poi subito **Magisk 31.1**.
Guida completa: [docs/GUIDA.md](docs/GUIDA.md).

## Kernel

- versione: `4.19.325-cip135-st19-nethunter-by-drhacker-0.17.3`
- base: `crdroidandroid/android_kernel_xiaomi_sdm660`, branch `17.0`, commit `b684c466c`
- toolchain: AOSP `clang-r416183b` (clang 12.0.5), `LTO_CLANG` + `CFI_CLANG` attivi come nell'originale
- `Image.gz-dtb` con 4 DTB accodati, AnyKernel3 (osm0sis), `do.systemless=1`

La stringa `nethunter by drhacker` compare in *Impostazioni → Versione kernel*, in recovery
durante il flash e in `dmesg` subito dopo la riga del kernel.

## Cosa aggiunge

- `mac80211` + `cfg80211` + wext: gli strumenti Kali vedono le schede USB come su Linux
- `ath9k_htc` (Atheros AR9271/AR7010): monitor mode **e** packet injection
- `rtl8xxxu` (RTL8188/8192/8723/8821AU) e `mt7601u`: monitor mode
- gadget USB: HID, F_FS, ACM, seriale, NCM/ECM (attacchi HID, USB Arsenal)
- Bluetooth HCI (UART/H4/RFCOMM/HIDP), `CONFIG_MODULES`, `SYSVIPC` per il chroot

## Come ci siamo arrivati

Il progetto è nato anni fa quasi per gioco, sperimentando il penetration testing su Android;
da lì è nata la guida divulgativa di [Syskrack Lab](https://syskracklab.cc/guida-all-installazione-di-kali-nethunter-su-android/).
Nel 2026, con Android 17 su `lavender`, il kernel della ROM non aveva più i driver NetHunter:
da qui la ricostruzione sulla stessa base.

Tappe principali: bootloop con clang 22 risolto usando `clang-r416183b`; conflitto di simboli
`ath9k_htc`/`qca-wifi-host-cmn` risolto rinominando in `ath9k_hst_*`; banner in `dmesg`;
packaging AnyKernel3; DTB byte-identici alla vanilla.

Cronologia completa: [docs/STORIA.md](docs/STORIA.md).

## Stato dei test

- ✅ Boot del kernel, versione e banner corretti
- ✅ Flash OrangeFox + Magisk 31.1
- ✅ App NetHunter 2026.2 + chroot Kali full arm64
- ✅ Attacco Bluetooth (non funzionava su Android precedenti)
- ⏳ Monitor mode, injection, HID: da testare

## Note importanti

- Il Wi-Fi **interno** non fa monitor mode: serve un adattatore USB OTG.
- Injection solo con Atheros AR9271 (o RTL8812AU con driver esterno, non incluso).
- Se ricompili: usa `clang-r416183b`. Con clang 22 il kernel va in bootloop immediato anche
  nella variante senza NetHunter.
- Testato su crDroid 13.1 (Android 17) per `lavender`. **Non flashare su altri dispositivi.**

## Avvertenza legale

Progetto a scopo **divulgativo, didattico e di studio**. Usa questi strumenti solo su
dispositivi e reti tuoi o per cui hai **autorizzazione scritta**. L'autore non è responsabile
di danni a dispositivi, dati o terzi, né di usi illeciti: il flash è a proprio rischio e
può bloccare l'avvio (tieni un backup di `boot`). Software fornito "AS IS", senza garanzie.
In Italia valgono gli artt. 615-ter e 617-quater c.p. e la normativa applicabile.

## Licenza e sorgenti (GPL-2.0)

Kernel **GPL-2.0** (`GPL-2.0 WITH Linux-syscall-note`): il testo è in [LICENSE](LICENSE) e
anche dentro lo zip. Il *corresponding source* è allegato a questa release
(`kernel-lavender-nethunter-r416-source.tar.gz`) e corrisponde a:

- **archivio**: tree già patchato + `patches/`, `configs/`, `anykernel/`, `scripts/` e
  `PROVENANCE.txt` con commit, hash ed elenco dei file modificati
- **base**: [`crdroidandroid/android_kernel_xiaomi_sdm660`](https://github.com/crdroidandroid/android_kernel_xiaomi_sdm660),
  branch `17.0`, commit `b684c466c`
- **modifiche**: le sole due patch in [`patches/`](patches/) — verificato sul tree di build che
  siano *tutte* le modifiche al kernel (7 file: ath9k `htc_drv_init.c`, `htc_drv_main.c`,
  `htc_drv_txrx.c`, `htc_hst.c`, `htc_hst.h`, `wmi.c`, più `init/main.c`)
- **configurazione**: defconfig della ROM + [`configs/nethunter.config`](configs/nethunter.config)
- **toolchain**: AOSP `clang-r416183b` (clang 12.0.5), `LLVM=1 LLVM_IAS=1`
- **ricostruzione automatica**: [`scripts/build.sh`](scripts/build.sh)

Nessuna modifica al kernel esiste solo come binario. Chi ridistribuisce questo zip deve
mantenere disponibili sorgente e patch (GPL-2.0). Se ripubblichi la release su XDA, usa il tag
`[GPL]` nel titolo del thread e linka questa sezione.
