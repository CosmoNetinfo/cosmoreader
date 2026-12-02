# CosmoNet Reader 2.1.0

La biblioteca e il lettore hanno una nuova interfaccia adattabile a telefono e desktop, con palette grafite e ciano, filtro dei documenti recenti e avanzamento di lettura visibile.

## Nuove funzioni

- Ricerca del testo nei PDF, con evidenziazione e navigazione tra i risultati.
- Evidenziatore per aree, disegno libero e note modificabili salvate sul dispositivo.
- Elenco delle annotazioni per raggiungerle, modificare le note o eliminare i segni.
- Esportazione di una copia PDF con le annotazioni visibili e stampa del documento.
- Pagina singola orizzontale, scorrimento continuo e doppia pagina.
- Schermo intero con F11, apertura file e stampa da tastiera, ripristino dello zoom.
- Trascinamento dei PDF nella biblioteca su Windows.
- Opzione per mantenere lo schermo acceso durante la lettura in primo piano.

## Correzioni

- Preferenze di ripresa e limite dei recenti applicati realmente al lettore.
- Gestione della barra delle pagine prima che il PDF sia pronto.
- Comandi e strumenti adatti anche a schermi stretti e testo ingrandito.
- Ripristino delle regole standard di compilazione e confezionamento Windows.
- README riscritto con schermate e istruzioni aggiornate.

## Da sapere

La ricerca richiede un PDF con testo: non include OCR. Le annotazioni rimangono nel database locale associato al percorso del file. La copia esportata con annotazioni contiene pagine convertite in immagini: il testo non è selezionabile e i moduli e i collegamenti non sono interattivi. Il PDF originale rimane intatto.

## Download

- Android: `app-arm64-v8a-release.apk` per la maggior parte dei dispositivi recenti; disponibili anche ARMv7 e x86_64.
- Windows 64 bit: `CosmoNetReader_2.1.0_Setup.exe`.

Gli APK sono distribuiti per installazione diretta e usano la configurazione di firma del progetto. Per aggiornare un’installazione precedente serve una firma compatibile; se il sistema rifiuta l’aggiornamento, conserva i documenti e i dati locali prima di decidere come procedere.
