# Installazione da zero — crDroid 13.1 (Android 17) + kernel NetHunter su Redmi Note 7

Questa guida copre il percorso **completo**: telefono con una custom recovery funzionante
(OrangeFox) → formattazione di Data → flash di crDroid 13.1 → primo avvio → flash del kernel
NetHunter e di Magisk.

Se il telefono ha **già** crDroid 13.1 e ti interessa solo il kernel, salta a
[`GUIDA.md`](GUIDA.md).

**Premessa.** Si dà per scontato che tu abbia già una custom recovery funzionante (OrangeFox)
installata. Per arrivare a quel punto — sblocco del bootloader e installazione della
recovery — esistono diverse guide in rete; il maintainer di crDroid per `lavender` pubblica
la sua nella pagina [How to install crDroid 13](https://crdroid.net/lavender/13/install), con
la recovery consigliata: [OrangeFox R11.3 per lavender](https://orangefox.download/release/686d20ec96cc4d3c956447e3).

> **Attenzione — stai cambiando ROM.** La formattazione di Data cancella **app, foto,
> messaggi, tutto** lo storage interno e rimuove la cifratura. Fai il backup prima di
> cominciare e leggi la sezione [Backup](#2-backup-obbligatorio).

---

## 1. Cosa ti serve

| Cosa | Dettaglio |
|---|---|
| Telefono | Redmi Note 7 / 7S — `lavender`, bootloader **sbloccato** |
| Recovery | OrangeFox aggiornata (R11.3 o successiva) |
| ROM | `crDroidAndroid-17.0-20261110-lavender-v13.1.zip` — 1.440.979.044 B (~1,3 GB) |
| Kernel | `kernel-lavender-nethunter-drhacker-r416.zip` — 23.092.837 B |
| Root | `Magisk-v31.1.zip` (o l'APK rinominato in `.zip`) |
| Opzionale | GApps per Android 17 (`gapps.zip`), da flashare **solo** insieme alla ROM |
| Memoria | **microSD** (o chiavetta OTG): la ROM e il kernel vanno lì, perché lo storage interno viene azzerato |
| Carica | batteria sopra il 50% |

La ROM si scarica dalla pagina ufficiale [crdroid.net/lavender/13](https://crdroid.net/lavender/13)
(host: SourceForge). Il kernel è nella [release v1.0.0](../../releases/tag/v1.0.0) di questo repo.

> Il file OTA ufficiale di crDroid per `lavender` ha il campo `firmware` vuoto: **non serve
> un pacchetto firmware separato**, la ROM include il firmware del dispositivo.

## 2. Backup obbligatorio

1. Riavvia in **OrangeFox** (assicurati di avere la recovery aggiornata).
2. **Backup** → seleziona almeno: **Boot**, **System**, **Vendor**, **Data**.
   Aggiungi **Persist** (e **EFS/Modem** se la tua recovery li espone): contengono dati
   identificativi del telefono come l'IMEI. Se si perdono, non si recuperano riflashando la ROM.
3. Salva il backup su **microSD** oppure copialo sul PC. Non lasciarlo nello storage interno:
   la formattazione di Data lo cancella.
4. **Rimuovi tutti gli account Google** dal telefono prima di wipe/formattazione
   (*Impostazioni → Account*). È la raccomandazione esplicita del maintainer crDroid: senza
   questo passaggio al primo avvio può scattare il **Factory Reset Protection (FRP)** e il
   telefono chiede le credenziali dell'account precedente.
5. Copia nella **microSD**: `crDroidAndroid-17.0-20261110-lavender-v13.1.zip`,
   `kernel-lavender-nethunter-drhacker-r416.zip`, `Magisk-v31.1.zip` e, se li usi, le GApps.

Se preferisci il backup da terminale della sola partizione di boot:

```bash
dd if=/dev/block/by-name/boot of=/sdcard/boot-stock.img
```

e copia `boot-stock.img` sul PC.

## 3. Verifica i file prima di flashare

Dal PC, dopo il download (la microSD va bene lo stesso, basta un terminale sul telefono):

```bash
sha256sum crDroidAndroid-17.0-20261110-lavender-v13.1.zip
# atteso: faf361019d92e98181523b8999ef6dad93917da05ee15fbee1b58cd17e1d50e6

sha256sum kernel-lavender-nethunter-drhacker-r416.zip
# atteso: 4f0a11bec31db95d6e73c47d7a9cae13697d7554f45f30620974167a6b8c27ba
```

L'hash della ROM è quello pubblicato da crDroid nel file OTA ufficiale
([`lavender.json`](https://github.com/crdroidandroid/android_vendor_crDroidOTA/blob/17.0/lavender.json),
build 2026-11-10); quello del kernel è in [`SHA256SUMS`](../SHA256SUMS) e nella release.
Se un hash non corrisponde, **non flashare**: riscarica.

## 4. Formattazione e flash della ROM

1. In **OrangeFox**: **Wipe** → **Format Data** → digita `yes`.
   Serve per il passaggio a crDroid 13.1: rimuove la cifratura precedente e azzera lo
   storage interno. È il passaggio che il maintainer indica come obbligatorio
   (*Factory Reset → Format data*) per evitare problemi di storage con la cifratura FUSE
   usata dalla ROM.
2. Torna al menu principale e, se la recovery non vede la microSD o `/data`, **Reboot →
   Recovery** una volta: dopo la formattazione alcune recovery hanno bisogno di rimontare
   le partizioni.
3. **Install** → assicurati che la memoria selezionata sia la **microSD** → seleziona
   `crDroidAndroid-17.0-20261110-lavender-v13.1.zip` → **swipe** per confermare.
   In alternativa, se hai un PC: *Apply Update → Apply from ADB* e `adb -d sideload crdroid.zip`.
4. **Solo se usi le GApps**: senza riavviare, flasha subito `gapps.zip` con lo stesso metodo.
   Le GApps vanno installate **prima** del primo avvio, non dopo.
5. **Reboot → System** e attendi **5–10 minuti**: il primo avvio di una ROM nuova è lento.
6. Durante la configurazione, se ti propone di installare la recovery di crDroid,
   **rifiuta**: così mantieni OrangeFox. Se la recovery viene comunque sovrascritta, la
   rimetti da PC in fastboot:

   ```bash
   fastboot flash recovery orangefox_R11.3_lavender.img
   ```

   e riavvia **direttamente in recovery** (Vol Su + Power), non nel sistema.

## 5. Verifica il primo avvio

Prima di flashare il kernel, assicurati che la ROM sia a posto:

- *Impostazioni → Info telefono*: **Android 17**, versione crDroid **13.1**, build `20261110`;
- Wi-Fi, chiamate, fotocamera e sensori funzionanti (serve da termine di confronto: se
  qualcosa non va **dopo** il kernel, sai che è il kernel);
- nessun messaggio di crittografia o di storage danneggiato.

Poi rientra in **OrangeFox** e fai un backup del solo **Boot**: è il kernel "buono" della ROM,
da ripristinare in un minuto se il flash del kernel NetHunter va storto.

## 6. Flash del kernel NetHunter e di Magisk

1. Sempre da **OrangeFox** → **Install** (dalla **microSD**) →
   `kernel-lavender-nethunter-drhacker-r416.zip` → **swipe**.
   In console deve comparire il banner `*        nethunter by drhacker              *` e
   `Installing kernel...`.
2. **Senza riavviare**, flasha subito `Magisk-v31.1.zip`. Il chroot Kali usa `mount --bind`
   e namespace: senza root non parte (resterebbe solo NetHunter Rootless, senza monitor mode
   né HID).
3. **Reboot → System**.
4. Verifica:

   ```bash
   su -c 'uname -a'      # deve contenere nethunter-by-drhacker-0.17.3
   su -c 'dmesg | grep -i nethunter'
   ```

   e in *Impostazioni → Info telefono → Versione kernel* deve comparire
   `nethunter-by-drhacker`.

Il resto — app NetHunter, chroot Kali, monitor mode, injection, HID — è in
[`GUIDA.md`](GUIDA.md).

> **Avviso del maintainer crDroid.** La pagina di installazione riporta: *"Custom kernels /
> mods may break sensors or camera on this ROM"*. Questo kernel **è** un kernel custom:
> sostituisce quello della ROM mantenendo la stessa base (`b684c466c`) e la stessa defconfig,
> ma i driver NetHunter aggiunti non sono testati dal maintainer crDroid. Se dopo il flash
> sensori o fotocamera smettono di funzionare, ripristina il backup di `Boot` del passo 5 e
> segnalalo nelle issue di questo repo, **non** a crDroid. Nel nostro test sul dispositivo
> boot, Bluetooth, app NetHunter e chroot funzionano; monitor mode, injection e HID sono
> ancora da verificare (vedi [Stato dei test](../README.md#stato-dei-test)).

## 7. Errori comuni

| Sintomo | Causa | Rimedio |
|---|---|---|
| `Updater process ended with ERROR: 1` | zip corrotto o device check | riverifica lo sha256, riscarica, controlla che il file sia per `lavender` |
| La ROM non vede la microSD | partizione non montata dopo Format Data | **Reboot → Recovery**, poi riprova da *Install* |
| Al primo avvio chiede l'account Google precedente | FRP | riavvia in recovery, rifai Format Data e completa il setup **senza** account, oppure usa le credenziali dell'account precedente |
| Bootloop dopo la ROM | flash incompleto o GApps sbagliate | rifai Format Data + flash della sola ROM, riavvia senza GApps |
| Bootloop dopo il kernel | flash incompleto | **Restore** del backup di Boot, oppure flash di `kernel-lavender-vanilla-r416.zip` |
| Magisk non installato dopo il riavvio | ramdisk ripatchato dalla ROM | riflasha `Magisk-v31.1.zip`: non tocca il kernel |
| OrangeFox sostituita dalla recovery di crDroid | la ROM ha sovrascritto la partizione | `fastboot flash recovery orangefox_R11.3_lavender.img`, poi riavvio in recovery |
| Sensori/fotocamera non funzionano dopo il kernel | kernel custom su ROM crDroid | ripristina il backup di Boot e usa il kernel della ROM |

## 8. Rollback

Dal più veloce:

1. **backup di Boot** del passo 5 → *Restore* → solo Boot;
2. flash di `kernel-lavender-vanilla-r416.zip` (kernel della ROM senza NetHunter);
3. da PC: `fastboot flash boot boot-stock.img`;
4. per tornare a un'altra ROM: stesso percorso del passo 4 con lo zip di quella ROM, dopo
   Format Data.

Per disinstallare solo NetHunter, tenendo kernel e root: app NetHunter → *Chroot Manager* →
*Remove*, poi disinstalla le app.

## 9. Riferimenti

- crDroid 13 per `lavender` — download e hash: <https://crdroid.net/lavender/13>
- crDroid 13 per `lavender` — istruzioni ufficiali: <https://crdroid.net/lavender/13/install>
- File OTA ufficiale (hash e metadati): <https://github.com/crdroidandroid/android_vendor_crDroidOTA/blob/17.0/lavender.json>
- OrangeFox per `lavender`: <https://orangefox.download/release/686d20ec96cc4d3c956447e3>
- GApps per Android 17: <https://sourceforge.net/projects/crdroid/files/gapps/>
- Magisk: <https://github.com/topjohnwu/Magisk/releases>

---

**Uso consentito.** Questo kernel e Kali NetHunter servono per test di sicurezza su
dispositivi e reti **tuoi** o per cui hai autorizzazione scritta. In Italia l'accesso abusivo
a sistemi informatici e l'intercettazione di comunicazioni sono reati (artt. 615-ter e
617-quater c.p.). Il flash è a tuo rischio: leggi il
[disclaimer legale](../README.md#disclaimer-legale) nel README.
