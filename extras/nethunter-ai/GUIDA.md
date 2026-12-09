# Cosa scrivere alla AI di NH-AI Master

Guida pratica: frasi pronte da copiare nella pagina `http://127.0.0.1:8099`.

La AI non esegue niente da sola. Tu scrivi la frase, lei propone fino a 3 comandi,
tu controlli e tocchi **Esegui i comandi scelti**.

## Regole per farsi capire

1. Una frase corta, un solo bersaglio. Esempio: `porte 192.168.1.1`.
2. Metti sempre l'indirizzo dentro la frase. La AI lo copia nei comandi.
3. Niente pipe, `;`, `&&`, `>`: la AI scarta i comandi con questi caratteri.
4. Usa solo programmi della lista ammessa (in fondo).
5. Massimo 3 comandi per richiesta.
6. Solo reti tue o con autorizzazione scritta.

Se la AI risponde a parole invece di dare comandi, scrivi solo il bersaglio:
`porte 192.168.1.1`. In quel caso il comando lo costruisce la regola locale.

## 1. Conoscere la tua rete

| Scrivi | Comando probabile | A cosa serve |
| --- | --- | --- |
| `la mia rete` | `ip -c a` / `ifconfig` | indirizzi e scheda attiva |
| `host attivi 192.168.1.0/24` | `nmap -sn 192.168.1.0/24` | quali dispositivi sono accesi |
| `tabella arp` | `ip neigh` | indirizzi MAC visti |
| `scansione arp 192.168.1.0/24` | `arp-scan --localnet` | dispositivi e produttore |
| `rotta verso 8.8.8.8` | `traceroute 8.8.8.8` | quali passaggi attraversa |
| `il gateway risponde` | `ping -c 4 192.168.1.1` | prova di raggiungibilità |

Consiglio: prima `host attivi`, poi scegli un bersaglio.

## 2. Porte e servizi

| Scrivi | Comando probabile |
| --- | --- |
| `porte 192.168.1.1` | `nmap -F 192.168.1.1` |
| `porte comuni su 192.168.1.10` | `nmap -F 192.168.1.10` |
| `servizi su 192.168.1.10` | `nmap -sV -F 192.168.1.10` |
| `sistema operativo di 192.168.1.10` | `nmap -O 192.168.1.10` |
| `porte 1-1000 su 192.168.1.10` | `nmap -p 1-1000 192.168.1.10` |
| `porte udp 192.168.1.10` | `nmap -sU -F 192.168.1.10` |
| `la porta 80 e aperta su 192.168.1.10` | `nc -zv -w 2 192.168.1.10 80` |

`-F` = 100 porte più comuni, veloce. Se manca `nmap`, la AI usa `nc`.

## 3. Web

| Scrivi | Comando probabile |
| --- | --- |
| `che sito gira su 192.168.1.10` | `whatweb http://192.168.1.10` |
| `intestazioni di 192.168.1.10` | `curl -sSI http://192.168.1.10` |
| `pagina iniziale di 192.168.1.10` | `curl -sS http://192.168.1.10` |
| `cartelle nascoste su 192.168.1.10` | `gobuster dir -u http://192.168.1.10 -w /usr/share/wordlists/dirb/common.txt` |
| `vulnerabilita web 192.168.1.10` | `nikto -h http://192.168.1.10` |
| `firewall web su 192.168.1.10` | `wafw00f http://192.168.1.10` |

`gobuster` e `nikto` sono lenti: metti il telefono in carica.

## 4. DNS, domini, WHOIS

| Scrivi | Comando probabile |
| --- | --- |
| `dns di example.org` | `dig example.org` |
| `record mx di example.org` | `dig MX example.org` |
| `nameserver di example.org` | `dig NS example.org` |
| `whois example.org` | `whois example.org` |
| `chi risponde a example.org` | `host example.org` |

## 5. Certificati e TLS

| Scrivi | Comando probabile |
| --- | --- |
| `certificato di example.org` | `sslscan example.org` |
| `certificato della porta 443 di 192.168.1.10` | `openssl s_client -connect 192.168.1.10:443` |
| `protocolli deboli su example.org` | `sslscan --no-colour example.org` |

## 6. Wi-Fi

| Scrivi | Comando probabile |
| --- | --- |
| `reti wifi intorno` | `iw dev` / `iwconfig` |
| `metto wlan0 in monitor mode` | `airmon-ng start wlan0` |
| `vedo i pacchetti su wlan0mon` | `airodump-ng wlan0mon` |
| `reti wifi vicine con i client` | `airodump-ng wlan0mon --band abg` |
| `fermo il monitor mode` | `airmon-ng stop wlan0mon` |

Attenzione: `airodump-ng` gira finché non lo fermi. La pagina mostra l'output a blocchi.

## 7. SMB, Windows, condivisioni

| Scrivi | Comando probabile |
| --- | --- |
| `condivisioni smb su 192.168.1.20` | `smbclient -L //192.168.1.20 -N` |
| `utenti smb su 192.168.1.20` | `enum4linux-ng 192.168.1.20` |
| `share nfs su 192.168.1.20` | `showmount -e 192.168.1.20` |
| `snmp su 192.168.1.20` | `snmpwalk -v2c -c public 192.168.1.20` |

## 8. Traffico

| Scrivi | Comando probabile |
| --- | --- |
| `vedo 20 pacchetti su wlan0` | `tcpdump -i wlan0 -c 20` |
| `traffico dns su wlan0` | `tcpdump -i wlan0 port 53 -c 20` |
| `porte in ascolto` | `ip -c a` (poi `nmap -F 127.0.0.1`) |

Sempre con `-c`: senza limite il comando non finisce.

## 9. Ricerca e strumenti avanzati

| Scrivi | Comando probabile |
| --- | --- |
| `exploit per apache 2.4` | `searchsploit apache 2.4` |
| `apri msfconsole` | `msfconsole -q` |
| `che kernel ho` | `uname -a` |
| `che utente sono` | `id` |

`msfconsole` è interattivo: dalla pagina non ci puoi scrivere dentro. Usalo dal terminale NetHunter.

## 10. Scorciatoie della pagina

Sotto la casella ci sono i tasti pronti: **Host attivi**, **Porte**, **WHOIS**, **Sito**.
Chiedono solo l'indirizzo e fanno il resto.

## Cosa non funziona (e cosa scrivere invece)

| Non scrivere | Perché | Scrivi invece |
| --- | --- | --- |
| `nmap -sV -p- 10.0.0.1 ; whoami` | il `;` è vietato | `servizi su 10.0.0.1` |
| `nmap 10.0.0.1 \| grep 80` | la pipe è vietata | `porte 10.0.0.1` e leggi l'output |
| `nmap 10.0.0.1 > out.txt` | `>` è vietato | leggi il risultato nella pagina |
| `wpscan --url esempio` | programma non in elenco | `vulnerabilita web esempio` (nikto) |
| `sudo nmap 10.0.0.1` | `sudo` non in elenco | il terminale NetHunter è già root |
| `scansiona tutto internet` | nessun bersaglio | `host attivi 192.168.1.0/24` |

## Programmi ammessi

`nmap`, `masscan`, `whois`, `dig`, `host`, `nslookup`, `ping`, `traceroute`,
`arp-scan`, `curl`, `wget`, `nikto`, `whatweb`, `gobuster`, `ffuf`, `wafw00f`,
`sslscan`, `openssl`, `enum4linux-ng`, `smbclient`, `smbmap`, `showmount`,
`snmpwalk`, `sqlmap`, `hydra`, `iw`, `iwconfig`, `ip`, `ifconfig`, `nc`,
`tcpdump`, `airmon-ng`, `airodump-ng`, `aireplay-ng`, `aircrack-ng`, `wifite`,
`msfconsole`, `searchsploit`, `uname`, `id`.

Per aggiungere un programma: `export NH_AGENT_ALLOW="... elenco ..."` prima di
`nhagent start`.

## Ordine consigliato per un test

1. `la mia rete` — che indirizzo ho.
2. `host attivi 192.168.1.0/24` — chi c'è.
3. `porte 192.168.1.X` — cosa espone il bersaglio.
4. `servizi su 192.168.1.X` — che versioni.
5. `che sito gira su 192.168.1.X` — se è web.
6. `certificato di ...` o `vulnerabilita web ...` — dettagli.
7. `exploit per <prodotto versione>` — ricerca, non attacco.

## Promemoria legale

Solo dispositivi tuoi o con autorizzazione scritta del proprietario.
La pagina tiene un log dei comandi eseguiti: serve a te per ricostruire il lavoro.

## Se la AI sbaglia

- Risposta a parole: scrivi `porte <ip>` o `dns <dominio>`.
- Comando scartato: guarda il motivo sotto il comando (carattere vietato, programma non in elenco, programma non installato).
- Troppo lenta: `nh-ai-serve stop` poi `nh-ai-serve start`, oppure passa al modello 0,5B.
