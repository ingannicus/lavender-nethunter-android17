# Guida completa — Kali NetHunter su Redmi Note 7 (lavender) + monitor mode

Questa guida copre tutto il percorso: dal telefono già con la ROM crDroid 13.1 (Android 17)
al chroot Kali funzionante, fino a mettere una scheda USB in monitor mode e catturare traffico.

> **Devi ancora installare la ROM?** Se arrivi da un'altra ROM e ti serve il passaggio
> completo — backup, Format Data, flash di crDroid 13.1 e poi del kernel — parti da
> [`INSTALLAZIONE.md`](INSTALLAZIONE.md).

Indice:

1. [Cosa ottieni e cosa non ottieni](#1-cosa-ottieni-e-cosa-non-ottieni)
2. [Cosa ti serve](#2-cosa-ti-serve)
3. [Prima di toccare niente: backup](#3-prima-di-toccare-niente-backup)
4. [Flash del kernel](#4-flash-del-kernel)
5. [Root con Magisk](#5-root-con-magisk)
6. [App NetHunter e chroot Kali](#6-app-nethunter-e-chroot-kali)
7. [Primo avvio del chroot](#7-primo-avvio-del-chroot)
8. [Quale adattatore Wi-Fi](#8-quale-adattatore-wi-fi)
9. [Monitor mode, passo per passo](#9-monitor-mode-passo-per-passo)
10. [Injection e cattura pacchetti](#10-injection-e-cattura-pacchetti)
11. [Attacchi HID (telefono → PC)](#11-attacchi-hid-telefono--pc)
12. [Troubleshooting](#12-troubleshooting)
13. [Ripristino / rollback](#13-ripristino--rollback)
14. [Riferimenti](#14-riferimenti)

---

## 1. Cosa ottieni e cosa non ottieni

**Ottieni**

- kernel con `mac80211`, `cfg80211` e `wext`: gli strumenti Kali (`airmon-ng`, `airodump-ng`,
  `aireplay-ng`, `wifite`, `bettercap`, `kismet`) vedono le schede USB come su un PC Linux;
- `ath9k_htc`: Atheros AR9271/AR7010 in monitor mode **e** packet injection;
- `rtl8xxxu` e `mt7601u`: altri adattatori USB in monitor mode (senza injection);
- gadget USB HID / seriale / rete: attacchi HID, NetHunter "USB Arsenal", ADB-like seriale;
- Bluetooth HCI, `CONFIG_MODULES` per caricare driver compilati a parte, `SYSVIPC` per il chroot.

**Non ottieni**

- monitor mode o injection **dal Wi-Fi interno**: il driver Qualcomm della ROM (qcacld) non
  espone la modalità monitor. Serve sempre un adattatore USB OTG;
- injection con schede Realtek/MediaTek: solo Atheros AR9271 (o RTL8812AU con driver
  esterno, non incluso in questo kernel);
- un sistema "pronto all'uso" senza root: il chroot richiede Magisk.

---

## 2. Cosa ti serve

**Hardware**

- Redmi Note 7 / 7S (`lavender`), bootloader sbloccato, recovery TWRP funzionante;
- cavo USB **dati** (non solo ricarica);
- adattatore USB OTG (USB-C → USB-A). Per schede che assorbono molta corrente
  (RTL8812AU, Alfa AWUS036ACH) serve un **hub OTG alimentato**;
- una scheda Wi-Fi USB compatibile (vedi [sezione 8](#8-quale-adattatore-wi-fi)).

**Software**

- la ROM `crDroidAndroid-17.0-*-lavender-v13.1`;
- Magisk **31.1**;
- almeno **8 GB liberi** per il chroot full;
- batteria sopra il 50% durante i flash.

---

## 3. Prima di toccare niente: backup

Da recovery (TWRP) → *Backup* → seleziona **Boot** ed esegui su SD/USB. In alternativa, da
recovery con il terminale:

```bash
dd if=/dev/block/by-name/boot of=/sdcard/boot-stock.img
```

Copia il file sul PC. Se un flash va storto, ripristinare `boot-stock.img` riporta il telefono
al kernel della ROM in un minuto, senza riflashare la ROM.

Tieni anche una copia dello zip della ROM sul telefono: serve se in futuro devi riflashare
`boot.img` da zero.

---

## 4. Flash del kernel

1. Copia `kernel-lavender-nethunter-drhacker-r416.zip` sul telefono.
2. Verifica l'hash (dal PC):

   ```bash
   sha256sum kernel-lavender-nethunter-drhacker-r416.zip
   # atteso: 4f0a11bec31db95d6e73c47d7a9cae13697d7554f45f30620974167a6b8c27ba
   ```

3. Recovery → *Install* → seleziona lo zip → swipe per flashare.
   In console deve comparire il banner `*        nethunter by drhacker              *`
   e `Installing kernel...`.
4. **Non riavviare ancora**: fai subito il [passo 5](#5-root-con-magisk) (Magisk).

Se sei insicuro, flasha prima `kernel-lavender-vanilla-r416.zip`: è il kernel della ROM
compilato da noi, senza opzioni NetHunter, e serve solo a capire se il telefono accetta
il pacchetto. Se boota quello, boota anche il NetHunter.

---

## 5. Root con Magisk

1. Recovery → *Install* → `Magisk-v31.1.zip` (o apk rinominato).
2. Riavvia.
3. Apri Magisk: deve dire *Installato* con una versione.
4. Al primo avvio di app che chiedono root, concedi il permesso.

**Se hai già il root**: l'AnyKernel3 usato negli zip ha `do.systemless=1` e rileva il ramdisk
già patchato, quindi in teoria il root sopravvive al flash del kernel. Se dopo il riavvio
Magisk risulta non installato, riflasha lo zip di Magisk: non tocca il kernel.

Perché serve Magisk: il chroot Kali viene montato con `mount --bind` e namespace, operazioni
che richiedono root. Senza root puoi solo usare NetHunter Rootless (niente monitor mode,
niente HID).

---

## 6. App NetHunter e chroot Kali

### 6.1 App

Installa **NetHunter Store** e da lì l'app **NetHunter** (versione 2026.2 o successiva):

- NetHunter Store: `https://store.nethunter.com/NetHunterStore.apk`
- APK diretto: `https://store.nethunter.com/repo/com.offsec.nethunter_2026061000.apk`

Dallo stesso store installa anche **Hacker's Keyboard** (tastiera con Ctrl/Alt/frecce: serve
per `airmon-ng`, `iw`, `vim`).

Al primo avvio l'app chiede:

- **permessi root** (Magisk) — obbligatorio;
- accesso a storage e notifiche — consigliato;
- esenzione dall'ottimizzazione batteria — consigliata, altrimenti Android uccide i servizi
  Kali in background.

Lascia le impostazioni predefinite dell'app (in particolare *HID*, *USB Arsenal* e
*Kali Services*).

### 6.2 Chroot

Nell'app: **Kali Chroot Manager** → *Download & Install* → scegli:

| Chroot | Download | Occupazione | Quando |
|---|---|---|---|
| **full** | ~1,6 GB | 5–6 GB | default: contiene tutto il necessario NetHunter |
| minimal | ~150 MB | ~1 GB | solo se hai poco spazio; installi a mano i pacchetti |

Riferimento diretto del rootfs full arm64 (se ti serve offline):
`https://kali.download/nethunter-images/current/rootfs/kali-nethunter-rootfs-full-arm64.tar.xz`

Il download va fatto in Wi-Fi e con il telefono in carica: sono decine di minuti.
Non interromperlo, il Chroot Manager non riprende da metà.

### 6.3 Metapackage

Finito il rootfs, sempre nel Chroot Manager, installa il metapackage **`kali-nethunter`**:
è quello che porta `aircrack-ng`, `wifite`, `bettercap`, `nmap`, `metasploit`, `tcpdump`,
gli script `nethunter`, e la configurazione pensata per Android. Aggiungi altri metapackage
solo se ti servono davvero: lo spazio si esaurisce in fretta.

---

## 7. Primo avvio del chroot

Dall'app: **NetHunter → Kali Services** (o il terminale integrato) → *Start* del chroot.

Per un terminale completo:

1. dal NetHunter Store installa **NetHunter Terminal** (o usa *KEX* per il desktop grafico);
2. apri il terminale e scegli sessione **KALI**;
3. sei root dentro il chroot. Per lavorare come utente `kali`:

   ```bash
   su - kali
   ```

Aggiorna una volta sola:

```bash
apt update && apt full-upgrade -y
```

Verifica che la rete del chroot funzioni:

```bash
ping -c 2 1.1.1.1
```

Se non risolve i nomi:

```bash
echo 'nameserver 1.1.1.1' > /etc/resolv.conf
```

Servizi utili (NetHunter → Kali Services): **SSH** (poi `ssh kali@IP-del-telefono` dal PC),
**Apache**, **Metasploit** (RPC). Attivali solo quando ti servono: consumano batteria.

---

## 8. Quale adattatore Wi-Fi

Il kernel include tre famiglie di driver. La differenza che conta è **injection**:

| Chipset / adattatori tipici | Driver nel kernel | Monitor | Injection |
|---|---|---|---|
| **Atheros AR9271** — Alfa AWUS036NHA, TP-Link TL-WN722N **v1**, Many “AR9271” cinesi | `ath9k_htc` | ✅ | ✅ |
| **Atheros AR7010** (schede dual-band AR9271-based) | `ath9k_htc` | ✅ | ✅ |
| Realtek **RTL8188CU/EU, RTL8192CU/EU, RTL8723AU, RTL8821AU** | `rtl8xxxu` | ✅ | ❌ |
| MediaTek **MT7601U** (adattatori piccoli/economici) | `mt7601u` | ✅ | ❌ |
| Realtek **RTL8812AU / RTL8811AU** (Alfa AWUS036ACH/AC1200) | ❌ non incluso | con driver esterno | con driver esterno |
| RTL8814AU, RTL88x2BU, schede recenti | ❌ | serve compilare il driver | dipende |

**Consiglio pratico**: prendi un **AR9271** (Alfa AWUS036NHA o TL-WN722N v1). È l'unico che
con questo kernel fa tutto senza compilare niente, e il consumo è basso: funziona anche
senza hub alimentato.

Gli RTL8812AU sono più potenti (5 GHz, 802.11ac) ma richiedono un driver compilato contro
questo kernel: è possibile perché `CONFIG_MODULES=y`, ma non è incluso qui.

---

## 9. Monitor mode, passo per passo

Presupposti: kernel NetHunter flashato, chroot avviato, adattatore collegato via OTG.

### 9.1 L'adattatore è riconosciuto?

Da Android (terminale root, fuori dal chroot):

```bash
su -c 'dmesg | tail -30'
su -c 'lsusb'          # se manca: apt install usbutils nel chroot, oppure usa `ls /sys/bus/usb/devices`
```

Devi vedere il VID/PID della scheda e righe del driver:

```
usb 1-1: new high-speed USB device number 3 using xhci-hcd
ath9k_htc 1-1:1.0: ath9k_htc: Firmware ath9k_htc/htc_9271-1.4.0.fw requested
ieee80211 phy1: Selected rate control algorithm 'minstrel_ht'
```

Se compare `phy1` e `wlan1` esiste, siamo a posto:

```bash
iw dev
```

```
phy#1
	Interface wlan1
		ifindex 12
		wdev 0x2
		addr 00:c0:ca:xx:xx:xx
		type managed
```

> Il Wi-Fi interno è `wlan0`/`phy0`: **non toccarlo**, serve alla connessione del telefono.
> Tutto il lavoro va fatto su `wlan1`.

### 9.2 Fermare i processi che tengono la scheda

Dentro il chroot, come root:

```bash
airmon-ng check
```

Se elenca `wpa_supplicant`, `dhcpcd`, `NetworkManager`, fermali **solo per la scheda esterna**.
`airmon-ng check kill` li uccide tutti, compresi quelli di `wlan0`: il telefono perde la rete
Wi-Fi (e il chroot la connessione per `apt`). Se ti serve la rete, usa il tethering USB o
lascia perdere `check kill` e prova direttamente il passo 9.3: spesso con una scheda USB
non gestita da Android non c'è nulla da fermare.

### 9.3 Attivare il monitor mode

Modo automatico:

```bash
airmon-ng start wlan1
iw dev            # comparirà wlan1mon, oppure wlan1 in type monitor
```

Modo manuale (funziona sempre, ed è quello che uso quando `airmon-ng` fa i capricci):

```bash
ip link set wlan1 down
iw dev wlan1 set type monitor
ip link set wlan1 up
iw dev wlan1 set channel 6
```

Verifica:

```bash
iw dev wlan1 info
```

```
Interface wlan1
	ifindex 12
	wiphy 1
	type monitor
	channel 6 (2437 MHz), width: 20 MHz, center1: 2437 MHz
	txpower 20.00 dBm
```

`type monitor` è la conferma. Se leggi `Operation not permitted`, vedi
[troubleshooting](#12-troubleshooting).

### 9.4 Catturare

```bash
airodump-ng wlan1
```

Vedrai la lista degli AP con BSSID, canale, cifratura e i client. Per catturare un canale
specifico:

```bash
airodump-ng -c 6 --bssid AA:BB:CC:DD:EE:FF -w /root/cap wlan1
```

Il cambio canale automatico lo fa `airodump-ng`; se usi `tcpdump` devi cambiarlo a mano:

```bash
iw dev wlan1 set channel 1
tcpdump -i wlan1 -w /root/cap.pcap
```

Per tornare in modalità normale:

```bash
ip link set wlan1 down
iw dev wlan1 set type managed
ip link set wlan1 up
```

---

## 10. Injection e cattura pacchetti

> **Attenzione alle build vecchie.** Con il kernel v1.0.0 (`0.17.3`) `aireplay-ng`, `iwconfig`
> e `airmon-ng` mandano il telefono in **kernel panic** (CFI failure su
> `cfg80211_wext_giwmode`) perché WEXT era registrato con firme incompatibili sotto CFI.
> Controlla `uname -r`: serve `0.17.4` o successivo (release v1.0.1). Con `iw` (nl80211)
> il problema non si presenta.

L'injection serve per deauth, handshake, beacon flood. **Solo con AR9271** (o driver esterno):

```bash
aireplay-ng --test wlan1
```

Output atteso:

```
Trying broadcast probe requests...
Injection is working!
```

Se dice `Injection is working` la scheda è pronta. Se dice `No Answer`, la scheda non fa
injection (Realtek/MediaTek) o il canale è sbagliato.

Esempio classico, solo su reti tue:

```bash
# 1. ascolto sul canale dell'AP
airodump-ng -c 6 --bssid AA:BB:CC:DD:EE:FF -w /root/hs wlan1

# 2. deauth di un client per forzare il 4-way handshake (in un'altra sessione)
aireplay-ng -0 5 -a AA:BB:CC:DD:EE:FF -c 11:22:33:44:55:66 wlan1

# 3. quando airodump scrive "WPA handshake", prova il dizionario
aircrack-ng -w /usr/share/wordlists/rockyou.txt /root/hs-01.cap
```

Se `rockyou.txt` non c'è: `apt install wordlists && gunzip /usr/share/wordlists/rockyou.txt.gz`.
Su `kali-nethunter` alcuni tool sono in `/usr/share/nethunter/`.

`wifite` fa tutto questo in automatico:

```bash
wifite --kill -i wlan1
```

---

## 11. Attacchi HID (telefono → PC)

Funziona **senza adattatori**: il telefono si presenta al PC come tastiera USB.

1. collega il telefono al PC bersaglio con il cavo dati;
2. app NetHunter → **HID Attacks** → *USB Function* → **HID** (o *Reset USB* se è già in MTP);
3. scegli un DuckyScript predefinito (es. *Windows: open calculator*) e premi **Execute**;
4. al primo uso l'app chiede di scaricare i componenti: accetta.

Per script tuoi: crea un file `.duck` in `/sdcard/nh_files/modules/` e comparirà nell'elenco.
Comandi di base del DuckyScript: `DELAY 1000`, `GUI r`, `STRING notepad`, `ENTER`.

Nota: mentre è in HID il telefono non fa MTP, quindi non vedi la memoria dal PC.
Per tornare: *USB Function* → **MTP**.

---

## 12. Troubleshooting

| Sintomo | Causa probabile | Rimedio |
|---|---|---|
| Bootloop subito dopo il flash | kernel compilato con toolchain sbagliata (LTO+CFI) | riflasha `kernel-lavender-vanilla-r416.zip` o ripristina `boot-stock.img`. Le build con clang 22 non bootano: è documentato nel README |
| Recovery: `Updater process ended with ERROR: 1` | zip corrotto o device check | riverifica sha256, riscarica, controlla che sia `lavender` |
| `wlan1` non appare | OTG senza alimentazione, cavo solo-ricarica, driver assente | `dmesg \| tail -30`, prova hub alimentato, cambia cavo |
| `dmesg` dice `firmware: failed to load` | kernel senza firmware AR9271 | dalla build `0.17.4` il firmware è **incorporato nel kernel** (`CONFIG_EXTRA_FIRMWARE`): se compare, stai usando una build precedente. Su quelle copia `htc_9271-1.4.0.fw` in `/vendor/firmware/ath9k_htc/` e in `/vendor/firmware/` |
| `iw: Operation not permitted` | SELinux enforcing | `su -c setenforce 0` (temporaneo); l'app NetHunter imposta permissive all'avvio del chroot |
| `airmon-ng start` crea `wlan1mon` ma non cattura | monitor mode senza canale | `iw dev wlan1mon set channel 6` |
| `Injection is working` non compare | scheda senza injection | serve AR9271; Realtek/MTK non iniettano |
| Chroot non parte | root negato, spazio, servizio non avviato | concedi root in Magisk, libera spazio, riavvia, riavvia il chroot dal Manager |
| `apt` non scarica | DNS del chroot | `echo 'nameserver 1.1.1.1' > /etc/resolv.conf` |
| App NetHunter si chiude da sola | ottimizzazione batteria | esenzione batteria + blocca l'app in background |
| Telefono caldo / batteria giù in fretta | scheda USB + monitor mode | normale: usa hub alimentato e monitor mode a intermittenza |

Diagnostica rapida da tenere a portata:

```bash
su -c 'uname -a'                       # deve contenere nethunter-by-drhacker
su -c 'dmesg | grep -iE "ath9k|usb 1-|phy" | tail -20'
iw dev; iw phy; lsusb
```

---

## 13. Ripristino / rollback

Tre modi, dal più veloce:

1. **ripatch del kernel vanilla**: recovery → flash `kernel-lavender-vanilla-r416.zip`.
   Torna il kernel della ROM (con la nostra versione, ma senza NetHunter). Il root Magisk
   resta se riflashi Magisk dopo.
2. **backup di boot**: recovery → *Restore* del backup fatto al passo 3, oppure
   `dd if=/sdcard/boot-stock.img of=/dev/block/by-name/boot`.
3. **da fastboot**:

   ```bash
   fastboot flash boot boot-stock.img
   ```

Per disinstallare solo NetHunter (mantenendo kernel e root): app NetHunter → *Chroot Manager*
→ *Remove*; poi disinstalla le app dal launcher.

---

## 14. Riferimenti

- Kali NetHunter — installazione: <https://www.kali.org/docs/nethunter/installing-nethunter/>
- NetHunter Chroot Manager: <https://www.kali.org/docs/nethunter/nethunter-chroot-manager/>
- NetHunter Store: <https://store.nethunter.com/>
- Chroot e immagini: <https://kali.download/nethunter-images/current/>
- Schede Wi-Fi supportate: <https://www.kali.org/docs/nethunter/wireless-cards/>
- AnyKernel3: <https://github.com/osm0sis/AnyKernel3>
- Kernel base: <https://github.com/crdroidandroid/android_kernel_xiaomi_sdm660>

---

**Uso consentito.** Monitor mode, deauth, injection e attacchi HID hanno senso solo su reti e
dispositivi tuoi o per cui hai autorizzazione esplicita. In Italia intercettare reti altrui è
reato (art. 617-bis c.p.): non è un dettaglio formale.
