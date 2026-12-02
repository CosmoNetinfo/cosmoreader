<p align="center">
  <img src="assets/icon.png" width="96" alt="Logo CosmoNet Reader">
</p>

# CosmoNet Reader

**I tuoi PDF, il tuo spazio di lettura.**

CosmoNet Reader è un lettore PDF per **Android e Windows**, senza pubblicità e senza account. Apri un documento dal dispositivo, consulta le pagine e ritrova i file recenti con il loro avanzamento di lettura.

[Scarica l’app](https://github.com/CosmoNetinfo/cosmoreader/releases/latest) · [Segnala un problema](https://github.com/CosmoNetinfo/cosmoreader/issues) · [cosmonet.info](https://www.cosmonet.info)

![Biblioteca di CosmoNet Reader su desktop](docs/images/library-desktop.png)

## Uno spazio dedicato ai documenti

La biblioteca raccoglie i PDF aperti di recente: nome, dimensione e pagina raggiunta sono visibili insieme. Un filtro per nome aiuta a ritrovare il documento; il menu di ogni scheda permette di rimuoverlo dai recenti senza eliminare il file originale.

L’interfaccia scura riprende i colori del logo CosmoNet. Sulle finestre ampie la navigazione rimane nella barra laterale; sugli schermi piccoli i contenuti si dispongono in una colonna e gli strumenti del lettore si raccolgono nel menu.

<p align="center">
  <img src="docs/images/library-mobile.png" width="320" alt="Biblioteca in formato compatto">
</p>

Le immagini mostrano l’interfaccia del codice presente in questo repository, con documenti dimostrativi. La release già pubblicata può avere un aspetto diverso.

## Cosa puoi fare

| Funzione | Comportamento |
| --- | --- |
| **Aprire PDF locali** | Seleziona un file dal dispositivo e leggilo con il motore PDFium, tramite pdfrx. |
| **Navigare nel documento** | Usa i comandi pagina, il cursore di avanzamento e lo zoom. |
| **Ritrovare una lettura** | Consulta i recenti e scegli se riprendere dall’ultima pagina salvata. |
| **Aggiungere segnalibri** | Salva una pagina e ritrovala nel pannello del documento. |
| **Consultare anteprime e indice** | Passa alle miniature o al sommario, se il PDF lo contiene. |
| **Gestire la biblioteca** | Filtra per nome, rimuovi un elemento o svuota i recenti. |
| **Personalizzare la ripresa** | Attiva la ripresa, scegli se chiedere conferma e imposta il limite dei recenti da 5 a 50. |

### Funzioni ancora da completare

La ricerca nel testo e le annotazioni hanno già componenti di interfaccia, ma **non sono ancora operative nel lettore**: il servizio di ricerca restituisce una lista vuota e la barra delle annotazioni non applica né salva modifiche al PDF. Non vanno considerate funzioni disponibili.

Stampa, modalità presentazione, trascinamento dei file, scelta della modalità di impaginazione e mantenimento dello schermo acceso non sono implementati nel flusso attuale. La presenza di una dipendenza o di una scorciatoia dichiarata nel sorgente non ne garantisce il funzionamento.

## Download e installazione

Apri la pagina [Releases](https://github.com/CosmoNetinfo/cosmoreader/releases) e scegli il pacchetto della versione che vuoi installare.

| Sistema | Pacchetto |
| --- | --- |
| Android | APK adatto all’architettura del dispositivo; normalmente `arm64-v8a` sui telefoni recenti. |
| Windows a 64 bit | Installer `CosmoNetReader_*_Setup.exe`, quando presente tra gli allegati della release. |

Su Android apri l’APK scaricato e, se richiesto, consenti l’installazione all’app con cui lo stai aprendo. Su Windows avvia il setup e segui la procedura guidata. I nomi e la disponibilità degli allegati dipendono dalla release: fai riferimento ai file effettivamente pubblicati.

## File e dati personali

La lettura dei PDF locali non richiede un account o un servizio cloud. Cronologia e posizione di lettura sono salvate nelle preferenze del dispositivo; i segnalibri sono conservati in un database SQLite locale. I caratteri dell’interfaccia usano la tipografia di sistema, senza download di font all’avvio.

Rimuovere un documento dai recenti non elimina il PDF, i segnalibri o la posizione di lettura salvata. I collegamenti al sito e a GitHub si aprono nel browser esterno e richiedono una connessione.

## Comandi da tastiera

| Comando | Azione |
| --- | --- |
| `Ctrl+O` nella biblioteca | Apri il selettore dei PDF. |
| `←` / `→` nel lettore | Pagina precedente / successiva. |
| `Home` / `End` nel lettore | Prima / ultima pagina. |
| `Ctrl+D` nel lettore | Aggiungi un segnalibro. |
| `Ctrl++` / `Ctrl+-` nel lettore | Aumenta / riduci lo zoom. |
| `Esc` nel lettore | Chiudi la ricerca e mostra i comandi. |

## Sviluppo

Il progetto usa Flutter e Dart. Il lockfile attuale richiede **Flutter 3.41 o successivo e Dart 3.11 o successivo**; il workflow di rilascio usa Flutter **3.41.7**.

Per Android servono Android SDK e gli strumenti richiesti da `flutter doctor`. Per Windows serve un ambiente Windows con Visual Studio e il workload **Sviluppo di applicazioni desktop con C++**. [Inno Setup 6](https://jrsoftware.org/isinfo.php) serve solo per creare l’installer.

```bash
git clone https://github.com/CosmoNetinfo/cosmoreader.git
cd cosmoreader
flutter pub get
flutter analyze
flutter test
flutter run -d windows
```

Per eseguire su Android, seleziona il dispositivo restituito da `flutter devices` con `flutter run -d <id-dispositivo>`.

```bash
# APK separati per architettura
flutter build apk --release --split-per-abi

# Applicazione Windows
flutter build windows --release

# Installer Windows, dopo la build
iscc installer.iss
```

Gli APK sono generati in `build/app/outputs/flutter-apk/`; la build Windows si trova in `build/windows/x64/runner/Release/`. Il progetto Android attuale usa la configurazione di firma debug anche per la build release: per una distribuzione con firma propria occorre configurare la chiave di rilascio.

### Struttura del codice

| Percorso | Contenuto |
| --- | --- |
| `lib/screens/` | Biblioteca, lettore e impostazioni. |
| `lib/widgets/` | Schede dei documenti e pannelli del lettore. |
| `lib/theme/` | Palette, tipografia e tema Material. |
| `lib/services/` | Preferenze, cronologia, stato di lettura e database. |
| `lib/models/` | Documenti recenti, segnalibri e modelli delle annotazioni. |
| `test/` | Verifiche dell’interfaccia e dei comportamenti della biblioteca. |
| `.github/workflows/build.yml` | Build Android e Windows e pubblicazione delle release sui tag `v*.*.*`. |

Il workflow di rilascio non sostituisce i controlli locali: prima di un tag verifica analisi, test, versione in `pubspec.yaml` e versione in `installer.iss`.

## Problemi e contributi

Per segnalare un problema, [apri una issue](https://github.com/CosmoNetinfo/cosmoreader/issues) indicando versione dell’app, sistema operativo, passaggi per riprodurlo e risultato atteso. Se il problema riguarda un PDF, allega un documento di prova privo di dati personali, quando possibile.

Il repository attualmente non contiene un file `LICENSE` per il codice dell’app. Le licenze delle dipendenze si possono consultare nelle impostazioni; non costituiscono una licenza del progetto.

Realizzato da **DanyWolf / CosmoNet** · [cosmonet.info](https://www.cosmonet.info)
