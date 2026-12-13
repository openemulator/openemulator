# Apple III: video

## Scopo

Usare OpenEmulator per giocare con un Apple III senza doverne comprare uno:
avviare SOS e il BASIC e, idealmente, la demo con il cavallo al galoppo.

## Stato attuale

- `AppleIIIVideo` non è registrata in `OEComponentFactory.cpp`, quindi il
  template "Apple III" non si apre.
- La classe è uno scheletro: temporizzazione, font, invio dell'immagine e
  selezione dei modi sono funzioni vuote. `buildHiresFont` scrive oltre il
  proprio buffer.
- Il template imposta `monitor`, `characterSet`, `tvSystem` e `fontStandard`,
  che la classe non riconosce.
- Registrata la classe in una copia di prova, la CPU parte, la ROM pulisce lo
  schermo e poi attende in `$FEBF` il flag CB2 della VIA E (fine quadro), che
  nessuno genera.

## Obiettivi e tappe

Ogni tappa si chiude con qualcosa di visibile e verificabile.

| Tappa | Contenuto | Riuscita quando |
|---|---|---|
| 1 | Temporizzazione e fine quadro, collegamento al monitor, set di caratteri, testo a 40 colonne | La schermata di avvio della ROM è leggibile |
| 2 | Testo a 80 colonne, avvio da disco, tastiera | SOS si avvia e si può digitare nel BASIC |
| 3 | Modi grafici dell'Apple III (e modo Apple II) | Ogni modo disegna correttamente; la demo gira |
| 4 | Colore (testo e grafica) | I colori corrispondono alla documentazione |

## Non obiettivi

- Perfezione al singolo ciclo (effetti video ottenuti cambiando modo a metà riga).
- Video PAL.
- Silentype, ProFile e altre periferiche non necessarie agli obiettivi.

## Anti-obiettivi

- Rompere l'Apple II o l'Apple-1: il loro codice non si tocca.
- Indovinare il comportamento dell'hardware quando esiste documentazione.

## Vincoli

- C++98, come il resto di `libemulation`.
- Le modifiche stanno nel submodule `libemulation` (fork dell'utente).
- Le immagini disco le procura l'utente. ROM e software Apple non vanno nei commit.

## Approcci considerati

1. **Completare `AppleIIIVideo` prendendo `AppleIIVideo` come modello** (scelto).
   La struttura è già quella, e l'Apple II resta intatto. Costo: un po' di
   codice simile in due classi.
2. **Derivare `AppleIIIVideo` da `AppleIIVideo`.** Meno duplicazione, ma memoria,
   font e modi sono diversi e servirebbe ristrutturare una classe che funziona.
3. **Solo il testo.** Più rapido, ma esclude la demo. Resta come tappe 1 e 2.

## Verifica

- Per ogni modo video: un test che riempie la memoria con un contenuto noto e
  controlla i pixel prodotti.
- Per ogni tappa: avvio della macchina e cattura della finestra.
- AddressSanitizer durante lo sviluppo.
- L'Apple II deve continuare ad avviarsi.

## Lasciato a chi implementa

Organizzazione interna della classe e tabelle di disegno. La mappa dei modi già
presente in `configureDraw` va confrontata con la documentazione (Apple III
Service Reference Manual, Standard Device Drivers Manual) prima di fidarsene.

## Rischi

Floppy, commutazione dei banchi, tastiera e altri componenti dell'Apple III non
sono mai stati provati insieme al video. Possono emergere difetti solo dalla
tappa 2 in poi.
