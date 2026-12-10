# MeteoPec

Progetto per l'esame di Programmazione Di Dispositivi Mobili e Interfacce Utente, sessione invernale A.A. 2026/27.

- **Nome:** Arlind Pecmarkaj
- **Matricola:** _da inserire_
- **Titolo:** MeteoPec, il meteo in vetro liquido
- **Versione:** 1.0 ([APK firmato nelle Release](https://github.com/Arlind-Pecmarkaj/MeteoPec/releases))

## L'idea

MeteoPec è un'app meteo scritta in Flutter, pensata per Android e che gira anche nel browser. Mostra il tempo per la posizione attuale e per le città che si seguono, con un'interfaccia che riprende lo stile "liquid glass": pannelli di vetro che sfocano e rifrangono un cielo animato, che cambia con il meteo e con l'ora del giorno.

Funzionalità principali:

- meteo attuale (temperatura, percepita, vento, umidità, pressione, UV), le prossime 24 ore e i prossimi 7 giorni, con il dettaglio ora per ora di ogni giorno
- un riassunto a parole della giornata ("Serve il cappotto. Niente pioggia in vista.") e la pioggia dei prossimi minuti
- qualità dell'aria (indice europeo, polveri sottili, NO₂, ozono) e pollini
- radar della pioggia delle ultime 2 ore sulla posizione del telefono
- avviso pioggia: una notifica se piove entro un'ora, anche ad app chiusa (solo Android)
- ricerca delle città, preferiti, unità di misura a scelta, tema chiaro e scuro
- funziona anche senza rete, con l'ultimo meteo scaricato

## Come si usa

L'app ha quattro pagine, che si cambiano con la barra di vetro in basso o scorrendo col dito:

| Pagina | Cosa c'è |
|---|---|
| **Home** | il meteo della città scelta: in alto il numero grande e la frase del giorno, poi le 24 ore, i 7 giorni e la qualità dell'aria |
| **Radar** | la mappa della pioggia, centrata sulla posizione, con l'animazione delle ultime 2 ore |
| **Città** | la posizione attuale in cima, poi i preferiti |
| **Opzioni** | tema, modalità telefono lento, avviso pioggia, unità di misura |

Le azioni più comuni:

- **cercare una città:** si scrive nella barra in alto, presente in tutte le pagine. Toccando un risultato la città si aggiunge ai preferiti e si apre in Home
- **cambiare città:** in Città si tocca una scheda; la prima, con la freccia, segue il GPS
- **togliere una città:** in Città si scorre la scheda verso sinistra
- **vedere un giorno:** in Home si tocca un giorno della settimana, si apre il dettaglio ora per ora
- **aggiornare:** in Home si trascina verso il basso
- **cambiare le unità:** in Opzioni si tocca l'unità voluta (°C/°F, km/h, m/s, mph, nodi, hPa, mmHg, inHg, mm, pollici)

| Home | 7 giorni | Dettaglio di un giorno | Opzioni |
|---|---|---|---|
| ![Home](docs/screenshots/home.png) | ![7 giorni](docs/screenshots/giorni.png) | ![Giorno](docs/screenshots/giorno.png) | ![Opzioni](docs/screenshots/opzioni.png) |

In orizzontale, e sui tablet, le pagine si dispongono su due colonne. Qui la versione web:

![Versione web in orizzontale](docs/screenshots/web.png)

## Tecnologia

### Struttura

```
lib/
  models/    dati (Weather, City, AirQuality, unità) letti dal JSON delle API
  services/  rete, disco, GPS, avviso pioggia: le pagine non li toccano mai
  state/     WeatherController, lo stato dell'app
  pages/     le quattro pagine e il dettaglio del giorno
  widgets/   vetro, barra, cielo animato, grafico delle temperature
  theme/     palette, tema chiaro e scuro, ThemeController
```

Lo stato sta in due `ChangeNotifier`: `WeatherController` (città, meteo di ognuna, unità, avviso pioggia) e `ThemeController` (tema e modalità lenta). Arrivano alle pagine con **provider**: chi legge con `context.watch` si ridisegna da solo quando cambiano, nei gestori degli eventi si usa `context.read`.

### Pacchetti

| Pacchetto | Perché |
|---|---|
| `provider` | gestione dello stato: porta i due controller a tutte le pagine |
| `http` | le chiamate ai servizi meteo |
| `shared_preferences` | salvataggio di preferiti, impostazioni e cache |
| `geolocator` | posizione GPS |
| `flutter_map`, `latlong2` | la mappa del radar |
| `liquid_glass_renderer` | i pannelli di vetro (rifrazione e riflessi con uno shader) |
| `workmanager` | il controllo della pioggia ogni 15 minuti in background |
| `flutter_local_notifications` | la notifica dell'avviso pioggia |

### Dati e rete

- **Open-Meteo** (senza chiave) per previsioni, ricerca delle città e qualità dell'aria (Copernicus CAMS)
- **Nominatim** (OpenStreetMap) per il nome del luogo dalle coordinate GPS
- **RainViewer** per le immagini del radar, sopra le mappe di Esri

Sul dispositivo, con `shared_preferences`, si salvano le città, le impostazioni e l'ultima risposta di ogni città in JSON. All'avvio l'app mostra subito la cache e intanto aggiorna; se la rete manca resta il dato vecchio, con l'ora dell'ultimo aggiornamento. Gli errori di rete e i permessi negati (posizione, notifiche) hanno un messaggio nella pagina invece di un crash.

### Scelte particolari

- **Cielo animato** disegnato a mano con un `CustomPainter`: sole, luna, stelle, nuvole, pioggia, neve e lampi sono funzioni del tempo, senza stato, e cambiando meteo la scena vecchia sfuma nella nuova.
- **Sfocatura sotto le barre** con uno shader GLSL scritto per l'app (`shaders/edge_blur.frag`): più il contenuto si avvicina alla barra, più è sfocato, senza scalini.
- **Animazioni a molla** (`lib/utils/spring.dart`) con la fisica di Flutter: la pillola della barra si allunga mentre corre, le schede si abbassano sotto il dito.
- **Modalità telefono lento** che sostituisce il vetro con pannelli semplici, per i telefoni dove gli shader pesano.
- **Layout adattivo** (`lib/utils/layout.dart`): una colonna in verticale, una colonna centrata sui tablet, due colonne in orizzontale.

### Piattaforme

L'app è fatta per **Android** e gira anche **nel browser** (`flutter run -d chrome`). Sul web c'è tutto tranne l'avviso pioggia, perché lì non esistono lavori in background né notifiche locali: l'interruttore nelle Opzioni non compare.

### Problemi risolti

- **Crash all'avvio della build di release:** dalla 2.5 `shared_preferences_android` (e `path_provider_android` dalla 2.3) usano JNI, e con questa versione di Flutter la libreria nativa non finiva nell'APK. Ho bloccato le due versioni precedenti in `pubspec.yaml`.
- **Eccezione cambiando pagina:** `liquid_glass_renderer` invertiva una matrice che per le pagine fuori schermo è nulla. In `third_party/liquid_glass_renderer` c'è una copia della libreria (licenza Apache 2.0) con una riga corretta (`tryInvert` invece di `inverted`), spiegata in `PATCH.md`.
- **Righe visibili nella sfocatura:** sfocare a fasce lasciava una riga sul testo tra una fascia e l'altra. Lo shader dedicato sfoca ogni pixel con la sua forza.
- **Frasi che contraddicono il numero grande:** la temperatura "di adesso" e quella dell'ora in corso possono differire di un grado, e le frasi ora partono dalla prima.

## Come avviarla

```
flutter pub get
flutter test          # non serve internet: rete, GPS e notifiche sono finti
flutter run           # sul telefono
flutter run -d chrome # nel browser
```

Per installare la release su un telefono senza perdere i dati si usa `adb install -r` (`flutter install` invece prima disinstalla):

```
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

### Firma delle release

Le release sono firmate con una chiave che non sta nel repository: un aggiornamento si installa sopra la versione precedente solo se è firmato con la stessa chiave. La chiave si crea una volta sola:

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

Senza `key.properties` la release si firma con la chiave di debug, che va bene solo per provarla.
