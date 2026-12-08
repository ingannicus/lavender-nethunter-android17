# Storia e cronologia tecnica

Questo documento racconta come è nato il progetto e come si è arrivati al kernel NetHunter
per Android 17 su Redmi Note 7 (`lavender`). Serve a rendere il lavoro riproducibile e a
documentare gli errori incontrati, così che chi ricompila non li ripeta.

## Le origini (anni fa, quasi per gioco)

Il progetto non nasce come prodotto: nasce come esperimento. L'idea era semplice — si può
trasformare un telefono Android in uno strumento di test di sicurezza portatile, senza
portarsi dietro un PC? All'epoca la risposta richiedeva di capire tre cose:

1. come si modifica e si ricompila un kernel Android;
2. come si porta il monitor mode su un telefono;
3. come si installa Kali NetHunter e il suo chroot.

Le prove iniziali erano fatte su dispositivi diversi, con ROM diverse, spesso con kernel
precompilati presi da altri progetti. Molte cose funzionavano a metà: il Wi-Fi interno non
faceva injection, gli adattatori USB venivano riconosciuti solo con alcuni driver, il chroot
si avviava solo con root e certi moduli.

## La guida divulgativa di Syskrack Lab (2020)

Da quella sperimentazione amatoriale è nata una guida divulgativa, pubblicata da
**Syskrack Lab** — associazione di promozione sociale e fablab in Basilicata, attiva dal
2014 — con lo scopo di diffondere la conoscenza e rendere riproducibile l'installazione di
Kali NetHunter su Android:

- [Guida all'installazione di Kali NetHunter su Android](https://syskracklab.cc/guida-all-installazione-di-kali-nethunter-su-android/)

La guida è dichiaratamente a scopo divulgativo e ricorda che l'associazione non si assume
responsabilità sull'uso delle informazioni. Lo stesso spirito è mantenuto in questo repo.

## 2026: Android 17 e il problema del kernel

Con l'aggiornamento a **crDroid 13.1 / Android 17**, il kernel della ROM per `lavender`
non conteneva più i driver necessari a NetHunter. Non esisteva una base pubblica
funzionante per questa combinazione, e i kernel NetHunter per `lavender` trovati in rete
erano fermo a kernel 4.4 e ad Android precedenti.

Da qui la decisione: ricostruire il kernel **sulla stessa base della ROM**, così da non
introdurre incompatibilità con il resto del sistema.

## Cronologia tecnica

### 1. Base e configurazione

- Sorgente: `crdroidandroid/android_kernel_xiaomi_sdm660`, branch `17.0`, commit `b684c466c`.
- Defconfig: `vendor/xiaomi/sdm660_defconfig` + `vendor/xiaomi/lavender.config`.
- Frammento aggiuntivo NetHunter: `configs/nethunter.config`.
- Comando: `make O=$OUT ARCH=arm64 CC=clang CLANG_TRIPLE=aarch64-linux-gnu- CROSS_COMPILE=aarch64-linux-gnu- LLVM=1 LLVM_IAS=1`, poi `olddefconfig` e `Image.gz-dtb`.

### 2. Il bootloop

Le prime due build — una **senza** NetHunter e una **con** NetHunter — si avviavano e si
spegnevano subito, senza log utili. Non era un problema di configurazione NetHunter: era la
**toolchain**.

Il kernel attiva `CONFIG_LTO_CLANG` e `CONFIG_CFI_CLANG`. Compilato con clang 22 l'immagine
si produce ma non regge l'avvio. La soluzione è stata usare **`clang-r416183b`**
(clang 12.0.5), la toolchain dichiarata in `build.config.common` del kernel. Con quella,
la build vanilla ha bootato al primo colpo.

Lezione: non disattivare LTO/CFI per far bootare; usare la toolchain giusta.

### 3. Il conflitto di simboli di ath9k

Abilitando `CONFIG_ATH9K_HTC=y` per l'Atheros AR9271, il link falliva: `ath9k_htc` e il
driver Wi-Fi Qualcomm `qca-wifi-host-cmn` esportavano gli stessi simboli
`htc_start`, `htc_stop`, `htc_connect_service`.

Soluzione (patch `0001`): rinominare i simboli interni di ath9k in `ath9k_hst_*`. Non
`ath9k_htc_*`, che collide con i callback mac80211.

### 4. Il banner

Patch `0002`: una riga in `init/main.c`, dentro `start_kernel()`, subito dopo
`pr_notice("%s", linux_banner);`:

```c
pr_notice("nethunter by drhacker\n");
```

Compare in `dmesg` e in *Impostazioni → Versione kernel*, e rende riconoscibile la build
anche a distanza di tempo.

### 5. Packaging AnyKernel3

- `Image.gz-dtb` con 4 DTB accodati.
- Pacchetto AnyKernel3 di osm0sis, `do.systemless=1`.
- Verifica: i DTB della build NetHunter sono risultati **byte-identici** a quelli della
  build vanilla (1.540.402 B, stesso sha256). Nessuna modifica hardware non voluta.

### 6. Verifica dell'immagine

Controllo delle stringhe nell'immagine compilata:

- `nethunter by drhacker`
- `ath9k_htc`
- `rtl8xxxu`
- `mt7601u`
- `g_serial`

e della versione kernel: `4.19.325-cip135-st19-nethunter-by-drhacker-0.17.3`.

### 7. Test sul dispositivo

1. Flash da **OrangeFox** (ultima versione stabile).
2. Flash di **Magisk 31.1**.
3. Riavvio: versione kernel corretta, banner presente.
4. App **Kali NetHunter 2026.2** + chroot Kali **full arm64**.
5. **Attacco Bluetooth** testato e funzionante — sulle versioni Android precedenti non
   funzionava.

### 8. Ancora da testare

- monitor mode con adattatore AR9271 (`airmon-ng start wlan1`, `iw dev wlan1 info`);
- packet injection (`aireplay-ng --test wlan1`);
- attacchi HID via gadget USB.

## Perché "primo" con cautela

La lista ufficiale dei kernel NetHunter
([nethunter.kali.org/kernels.html](https://nethunter.kali.org/kernels.html)) elenca 275
kernel su 14 versioni di Android; la più recente è **Android 16**. Android 17 non compare, e
`lavender` non è tra i dispositivi supportati ufficialmente.

Per questo la formulazione usata è **"a nostra conoscenza il primo kernel NetHunter
pubblicato per `lavender` su Android 17"**: descrive un fatto verificabile (assenza nella
lista ufficiale e nella ricerca pubblica) senza pretendere di escludere build private.

### 8. v1.0.1 — CFI/WEXT, Bluetooth USB, firmware AR9271

Dopo la v1.0.0 sono arrivati i test di un altro sviluppatore sullo stesso tree (`b684c466c`),
con la stessa toolchain e la stessa accoppiata LTO+CFI. Il risultato più importante: il kernel
va in **panic alla prima ioctl WEXT**, quindi con `aireplay-ng`, `iwconfig`, `airmon-ng`.

Causa: `net/wireless/wext-compat.c` registra i 32 handler compat con un cast `(iw_handler)`
su funzioni che prendono il membro specifico di `union iwreq_data` (`u32 *mode`,
`struct iw_freq *`, …). Con `CONFIG_CFI_CLANG=y` la chiamata indiretta non corrisponde alla
firma e il kernel si ferma con `CFI failure (target: cfg80211_wext_giwmode.cfi_jt)`.
La ROM non lo incontra perché tiene `CONFIG_CFG80211_WEXT` spento; NetHunter lo accende.
La verifica è stata fatta **sulla nostra stessa build v1.0.0**, estraendo la config dal
`Image.gz-dtb` pubblicato: `CONFIG_CFI_CLANG=y`, `CONFIG_CFG80211_WEXT=y`, codice non toccato.

Correzione (`patches/0003`, di _pirat3): wrapper con la firma esatta di `iw_handler` che
inoltrano la chiamata alla funzione originale. Stesso comportamento, simboli esportati
invariati; nel `vmlinux` ogni wrapper ha il proprio ingresso `.cfi_jt`.

Nella stessa release:

- `CONFIG_BT_HCIBTUSB` (+ `_BCM`, `_RTL`): senza, un dongle USB non diventa mai `hci0`
  (c'era solo HCI su UART, cioè il Bluetooth interno);
- firmware AR9271 incorporato con `CONFIG_EXTRA_FIRMWARE` (prima dipendevamo dal firmware
  scritto in `/vendor` dalla ROM, affermazione mai verificata: ora non serve più);
- `CONFIG_IP_NF_TARGET_TTL=y` per tethering/MITM;
- versione kernel `0.17.4`, per distinguere la build corretta dalla `0.17.3`.

Non ancora verificato su dispositivo: flash della 0.17.4, `aireplay-ng --test` in monitor
mode, HID e Bluetooth con dongle.
