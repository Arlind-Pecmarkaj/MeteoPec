# MeteoPec

Progetto per l'esame di Programmazione Di Dispositivi Mobili e Interfacce Utente, sessione invernale A.A. 2026/27.

Nome: Arlind Pec
Matricola: _da inserire_

Versione attuale: 1.0

## L'idea

MeteoPec è un'app meteo per Android scritta in Flutter. Mostra il tempo attuale e le previsioni per le città che si seguono, con un'interfaccia che prova a rifare lo stile "liquid glass" visto da Apple negli ultimi anni: pannelli di vetro semitrasparenti, sfocatura dello sfondo, riflessi sui bordi.

Lo sfondo cambia in base al meteo (sereno, nuvoloso, pioggia, notte) e fa da base per i pannelli in vetro, che senza qualcosa di colorato dietro non si vedrebbero.

## Funzionalità previste

Quello che segue è il piano, non lo stato attuale. Man mano che le cose vengono fatte le spunto.

### Meteo

- [x] Meteo attuale: temperatura, temperatura percepita, condizioni, vento, umidità, pressione, indice UV
- [x] Previsione oraria per le prossime 24 ore
- [x] Previsione per i prossimi 7 giorni con minima e massima
- [x] Alba e tramonto
- [x] Qualità dell'aria (indice europeo EAQI, polveri sottili, NO₂, ozono) e pollini, dal servizio Copernicus CAMS tramite Open-Meteo
- [x] Posizione corrente tramite GPS, nella Home (si aggiorna da sola) e nel radar
- [x] Radar della pioggia delle ultime 2 ore, centrato sulla posizione (RainViewer)
- [x] Avviso pioggia: una notifica se piove entro un'ora, anche ad app chiusa (controllo ogni 15 minuti con WorkManager)
- [x] Ricerca di una città per nome
- [x] Lista di città preferite, con possibilità di aggiungerle e toglierle
- [x] Cambio di unità: temperatura (°C/°F), vento (km/h, m/s, mph, nodi), pressione (hPa, mmHg, inHg), pioggia (mm, pollici)

### Interfaccia

- [x] Palette di tre colori: bianco e azzurro come base, arancio per gli accenti
- [x] Pannelli in stile liquid glass (blur, bordo a gradiente, riflesso)
- [x] Barra di navigazione in basso in vetro
- [x] Sfondo animato che dipende dalle condizioni e dall'ora del giorno
- [x] Animazioni a molla nei controlli e nelle transizioni tra schermate (fisica di Flutter, vedi lib/utils/spring.dart)
- [x] Layout adattivo: verticale e orizzontale, telefono e tablet
- [x] Tema scuro con il nero al posto del bianco
- [x] Icona "PeC" con la C a forma di sole: icona adattiva vettoriale, anche a tema su Android 13+ (disegno in design/icon.svg)

### Dati e persistenza

- [x] Dati da un servizio meteo remoto via HTTP (Open-Meteo, non serve una chiave)
- [x] Geocoding delle città con lo stesso servizio, e nome del luogo dalla posizione con Nominatim (OpenStreetMap)
- [x] Salvataggio sul dispositivo di preferiti, unità e tema
- [x] Cache dell'ultimo meteo scaricato, così l'app mostra qualcosa anche senza rete
- [x] Gestione degli errori di rete e dei permessi di posizione e notifiche negati

## Schermate

1. Home: meteo della posizione attuale o della città scelta, orario e settimanale
2. Radar: mappa della pioggia sulla posizione del telefono, con l'animazione delle ultime 2 ore. Se il permesso di posizione è negato mostra la città della Home
3. Città: la posizione attuale in cima, poi i preferiti e la ricerca
4. Opzioni: unità di misura, tema, avviso pioggia, informazioni

La navigazione tra le schermate è con la barra in basso o scorrendo col dito. La pillola della barra si sposta con una molla e si allunga un poco mentre corre; città, giorni e scelte nelle Opzioni si abbassano sotto il dito e tornano su con una molla.

## Screenshot

Da aggiungere.

## Come avviarla

```
flutter pub get
flutter test   # non serve internet: rete, GPS e notifiche sono finti
flutter run
```

Sul telefono conviene installare la build di release con `adb install -r`, che aggiorna l'app senza cancellarne i dati (`flutter install` invece prima la disinstalla):

```
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

## Release

L'APK firmato si scarica dalle [Release](https://github.com/Arlind-Pecmarkaj/MeteoPec/releases) su GitHub. Le release sono firmate con una chiave che non è nel repository: un aggiornamento si installa sopra la versione precedente solo se è firmato con la stessa chiave, quindi la chiave non va persa.

La chiave si crea una volta sola, fuori dalla cartella del progetto:

```
keytool -genkey -v -keystore C:/Users/<utente>/meteopec-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias meteopec
```

e si collega alla build con `android/key.properties`, che git ignora:

```
storeFile=C:/Users/<utente>/meteopec-release.jks
storePassword=...
keyAlias=meteopec
keyPassword=...
```

Senza `key.properties` la build di release si firma con la chiave di debug, che va bene solo per provarla sul proprio telefono.

## Librerie modificate

`third_party/liquid_glass_renderer` è una copia della libreria del vetro (1.0.0-dev.3, licenza Apache 2.0) con una sola riga corretta: cambiando pagina lanciava un'eccezione per una trasformazione non invertibile. Il perché è in `third_party/liquid_glass_renderer/PATCH.md`; la copia si toglie da `pubspec.yaml` (`dependency_overrides`) quando esce una versione corretta.
