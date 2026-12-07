# v1.0.0 — Kali NetHunter per Redmi Note 7 (lavender) su Android 17

Primo kernel NetHunter per Xiaomi Redmi Note 7 / 7S (`lavender`, SDM660) basato sul kernel
di **crDroid 13.1 / Android 17**: a nostra conoscenza non esisteva una build funzionante per
questa combinazione ROM + NetHunter.

## Download

| File | Dimensioni | sha256 |
|---|---|---|
| `kernel-lavender-nethunter-drhacker-r416.zip` | 23.092.837 B | `4f0a11bec31db95d6e73c47d7a9cae13697d7554f45f30620974167a6b8c27ba` |
| `kernel-lavender-vanilla-r416.zip` (controllo, senza NetHunter) | 21.406.204 B | `6034bfc1e593f11f067760ea6991f17432761c36a0adb793482a16c0863e8267` |

Flash da recovery (OrangeFox, ultima versione stabile), poi subito **Magisk 31.1**. Guida completa: [docs/GUIDA.md](docs/GUIDA.md).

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

## Note importanti

- Il Wi-Fi **interno** non fa monitor mode: serve un adattatore USB OTG.
- Injection solo con Atheros AR9271 (o RTL8812AU con driver esterno, non incluso).
- Se ricompili: usa `clang-r416183b`. Con clang 22 il kernel va in bootloop immediato anche
  nella variante senza NetHunter — è il motivo per cui questa release esiste con quella toolchain.
- Testata su crDroid 13.1 (Android 17) per `lavender`. Non flashare su altri dispositivi.

## Procedura verificata

1. backup di `boot`
2. flash `kernel-lavender-nethunter-drhacker-r416.zip`
3. flash Magisk
4. riavvio: *Versione kernel* = `4.19.325-cip135-st19-nethunter-by-drhacker-0.17.3`
5. app NetHunter 2026.2 + chroot Kali full arm64 + metapackage `kali-nethunter`
6. adattatore AR9271 → `airmon-ng start wlan1` → `airodump-ng wlan1` → `aireplay-ng --test wlan1`

## Licenza

Kernel GPL-2.0. Sorgente: fork crDroid al commit indicato in `scripts/build.sh` + le patch in
`patches/`. Vedi [LICENSE](LICENSE).
