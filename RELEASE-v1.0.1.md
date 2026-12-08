# v1.0.1 — corretto il panic CFI/WEXT, Bluetooth USB, firmware AR9271

Aggiornamento del kernel NetHunter per Xiaomi Redmi Note 7 / 7S (`lavender`, SDM660) su
**crDroid 13.1 / Android 17**. Versione kernel: `4.19.325-cip135-st19-nethunter-by-drhacker-0.17.4`.

**Se hai la v1.0.0 (0.17.3), aggiorna.** Quel kernel si riavvia (kernel panic) alla prima
operazione WEXT su un adattatore USB: `aireplay-ng`, `aireplay-ng --test`, `iwconfig`,
`airmon-ng`. Non è un problema della ROM né della chiavetta: è CFI sui handler WEXT.

## Download

| File | Dimensioni | sha256 |
|---|---|---|
| `kernel-lavender-nethunter-drhacker-r416-v1.0.1.zip` | 23.117.309 B | `adf7266ea4278f9ea58814643053d5f529007495109bd8f98d320a45655ef896` |
| `kernel-lavender-nethunter-r416-source-v1.0.1.tar.gz` | 203.316.476 B | `6dcc6b4fb46ad0c6954843e97316037c1235233b5f3c2ae9efae621ad79974c5` |

Il primo è lo zip da flashare (AnyKernel3, `do.systemless=1`). Il secondo è il **sorgente
completo** (GPL-2.0) con il tree già patchato, le tre patch, la config, il firmware
incorporato e `PROVENANCE.txt`.

## Cosa cambia

1. **Panic CFI/WEXT risolto** (`patches/0003`). `net/wireless/wext-compat.c` registrava 32
   handler con un cast `(iw_handler)` su funzioni con prototipo diverso (`u32 *mode` invece
   di `union iwreq_data *`); con `CONFIG_CFI_CLANG=y` + `CONFIG_CFG80211_WEXT=y` ogni
   chiamata è un type mismatch:

   ```
   Kernel panic - not syncing: CFI failure (target: cfg80211_wext_giwmode.cfi_jt)
   ```

   La patch registra wrapper con la firma esatta di `iw_handler` che inoltrano la chiamata
   alla funzione originale: comportamento invariato, simboli esportati invariati.
   Segnalazione e patch di [_pirat3](https://github.com/thingsmart), verificate da lui su
   Android 17 con la stessa base (`b684c466c`) e la stessa toolchain.
2. **Bluetooth con dongle USB**: `CONFIG_BT_HCIBTUSB=y`, `CONFIG_BT_HCIBTUSB_BCM=y`,
   `CONFIG_BT_HCIBTUSB_RTL=y`. Prima c'era solo HCI su UART (Bluetooth interno): un dongle
   USB non diventava mai `hci0`.
3. **Firmware AR9271 incorporato nel kernel**: `CONFIG_EXTRA_FIRMWARE="ath9k_htc/htc_9271-1.4.0.fw htc_9271.fw"`,
   file da linux-firmware in `firmware/` del tree. La chiavetta parte anche se la ROM non ha
   il firmware in `/vendor/firmware/`.
4. **`CONFIG_IP_NF_TARGET_TTL=y`**: utile per tethering/MITM.

## Verifica fatta su questa build

Config estratta dal `Image.gz-dtb` pubblicato (`scripts/extract-ikconfig`):

```
CONFIG_LOCALVERSION="-nethunter-by-drhacker-0.17.4"
CONFIG_CC_VERSION_TEXT="Android (7284624, based on r416183b) clang version 12.0.5 ..."
CONFIG_CFI_CLANG=y
CONFIG_CFG80211_WEXT=y
CONFIG_ATH9K_HTC=y
CONFIG_BT_HCIBTUSB=y
CONFIG_BT_HCIBTUSB_RTL=y
CONFIG_IP_NF_TARGET_TTL=y
CONFIG_EXTRA_FIRMWARE="ath9k_htc/htc_9271-1.4.0.fw htc_9271.fw"
```

Nel `vmlinux` della build i wrapper sono presenti con il proprio ingresso CFI
(`cfg80211_wext_giwmode_iw$….cfi_jt`), quindi il cast incompatibile non è più nel percorso
delle ioctl. Nel tree `git diff --name-only` restituisce 8 file: i 7 della v1.0.0 più
`net/wireless/wext-compat.c`.

**Non ancora fatto** (serve il telefono): flash della 0.17.4, `aireplay-ng --test` in monitor
mode, HID, Bluetooth con dongle. La 0.17.3 era bootata e funzionante lato kernel/chroot;
la 0.17.4 cambia solo i punti elencati.

## Aggiornare dalla v1.0.0

1. backup di `boot` da recovery;
2. flash di `kernel-lavender-nethunter-drhacker-r416-v1.0.1.zip`;
3. flash di **Magisk 31.1** subito dopo;
4. riavvio e verifica: *Impostazioni → Versione kernel* deve contenere `0.17.4`;
5. `su -c 'uname -r'` per conferma, poi test con `aireplay-ng --test wlan1`.

Chi ha formattato da poco può seguire [`docs/INSTALLAZIONE.md`](docs/INSTALLAZIONE.md);
procedura operativa completa in [`docs/GUIDA.md`](docs/GUIDA.md).

## Conformità GPL-2.0

Base: `crdroidandroid/android_kernel_xiaomi_sdm660`, branch `17.0`, commit `b684c466c`.
Modifiche: `patches/0001` (rinomina simboli `ath9k_htc`), `patches/0002` (banner),
`patches/0003` (WEXT/CFI). Config: defconfig + `lavender.config` della ROM +
`configs/nethunter.config`. L'archivio sorgente è allegato a questa release e ricostruisce
esattamente il binario pubblicato; `PROVENANCE.txt` riporta commit, comando di build, hash
e provenienza del firmware.

Progetto e guida realizzati da **Rocco Degiacomo** — [`ingannicus`](https://github.com/ingannicus).
Uso consentito solo su dispositivi propri o con autorizzazione scritta; nessuna responsabilità
dell'autore per danni derivanti dall'uso. Dettagli nel [README](README.md).
