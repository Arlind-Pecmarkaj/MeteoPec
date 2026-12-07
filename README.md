# MeteoPec

Progetto per l'esame di Programmazione Di Dispositivi Mobili e Interfacce Utente, sessione invernale A.A. 2026/27.

Nome: Arlind Pec
Matricola: _da inserire_

## L'idea

MeteoPec è un'app meteo per Android scritta in Flutter. Mostra il tempo attuale e le previsioni per le città che si seguono, con un'interfaccia che prova a rifare lo stile "liquid glass" visto da Apple negli ultimi anni: pannelli di vetro semitrasparenti, sfocatura dello sfondo, riflessi sui bordi.

Lo sfondo cambia in base al meteo (sereno, nuvoloso, pioggia, notte) e fa da base per i pannelli in vetro, che senza qualcosa di colorato dietro non si vedrebbero.

## Funzionalità previste

Quello che segue è il piano, non lo stato attuale. Man mano che le cose vengono fatte le spunto.

### Meteo

- [ ] Meteo attuale: temperatura, temperatura percepita, condizioni, vento, umidità, pressione, indice UV
- [ ] Previsione oraria per le prossime 24 ore
- [ ] Previsione per i prossimi 7 giorni con minima e massima
- [ ] Alba e tramonto
- [ ] Posizione corrente tramite GPS
- [ ] Ricerca di una città per nome
- [ ] Lista di città preferite, con possibilità di aggiungerle e toglierle
- [ ] Cambio di unità (°C/°F, km/h/mph)

### Interfaccia

- [ ] Palette di tre colori: bianco e azzurro come base, arancio per gli accenti
- [ ] Pannelli in stile liquid glass (blur, bordo a gradiente, riflesso)
- [ ] Barra di navigazione in basso in vetro
- [ ] Sfondo animato che dipende dalle condizioni e dall'ora del giorno
- [ ] Animazioni a molla nei controlli e nelle transizioni tra schermate
- [ ] Layout adattivo: verticale e orizzontale, telefono e tablet
- [ ] Tema scuro con il nero al posto del bianco, da valutare quando si vede la resa

### Dati e persistenza

- [ ] Dati da un servizio meteo remoto via HTTP (Open-Meteo, non serve una chiave)
- [ ] Geocoding delle città con lo stesso servizio
- [ ] Salvataggio sul dispositivo di preferiti, unità e tema
- [ ] Cache dell'ultimo meteo scaricato, così l'app mostra qualcosa anche senza rete
- [ ] Gestione degli errori di rete e dei permessi di posizione negati

## Schermate

1. Home: meteo della città selezionata, orario e settimanale
2. Città: preferiti e ricerca
3. Impostazioni: unità, tema, informazioni

La navigazione tra le schermate è con la barra in basso.

## Screenshot

Da aggiungere.

## Come avviarla

Da aggiungere quando c'è qualcosa da avviare.
