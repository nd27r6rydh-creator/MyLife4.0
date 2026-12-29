# Life 2027 · Biaso — app nativa per iPhone

Progetto Swift 5 / SwiftUI con interfaccia nero-rossa, destinazione iOS 16 o successivo. Non è un sito aggiunto alla schermata Home: il progetto produce un'app iOS nativa. Non modifica il sito esistente né i planner di Andrea e Marco.

## 1. I file

Estrai tutto il contenuto dello ZIP. Nella cartella Life2027Biaso-iOS trovi:
- Life2027Biaso.xcodeproj — progetto Xcode.
- Life2027Biaso/ — sorgenti Swift e icona.
- .github/workflows/build-ios.yml — compilazione su macOS tramite GitHub Actions.
- Tests/ModelSmoke.swift — controlli automatici dei modelli, delle date e del backup.
- Questo README.

Non è incluso un IPA già compilato. Il primo avvio di GitHub Actions effettuerà la vera compilazione e i test su macOS. Questo ambiente non dispone di Xcode, quindi non è stato possibile verificarne l'installazione su un iPhone reale.

## 2. Crea il repository dal tuo Windows 11

1. Crea un account gratuito su https://github.com e accedi.
2. Scarica GitHub Desktop da https://desktop.github.com/ e installalo; accedi al tuo account.
3. In GitHub Desktop scegli File > New repository. Nome: Life2027Biaso-iOS. Scegli un percorso locale (es. Documenti/GitHub). Non aggiungere un README o una licenza automaticamente. Crea il repository.
4. Scegli Repository > Show in Explorer. Si apre la cartella del repository appena creato.
5. Copia **il contenuto** della cartella estratta dal nostro ZIP nella cartella appena creata. Devono trovarsi direttamente lì Life2027Biaso.xcodeproj, Life2027Biaso, Tests, .github e README.md. Non copiare una seconda cartella Life2027Biaso-iOS dentro al repository.
6. In GitHub Desktop dovresti vedere i file nuovi nella scheda Changes. Scrivi come Summary "Progetto iniziale Life 2027" e premi Commit to main.
7. Premi Publish repository. Mantieni selezionato **Keep this code private** e pubblica il repository.

GitHub Desktop: https://docs.github.com/en/desktop/overview/creating-your-first-repository-using-github-desktop

Non caricare nel repository backup personali, credenziali Apple o file con dati privati.

## 3. Genera il file .ipa dal browser

1. In GitHub Desktop scegli Repository > View on GitHub.
2. Nel repository apri la scheda Actions. Se richiesto, abilita GitHub Actions.
3. Seleziona il workflow **Compila app iPhone**.
4. Premi Run workflow (ramo main), quindi il pulsante verde Run workflow.
5. Aspetta che il workflow finisca. Il primo passaggio esegue dei test dei modelli, il successivo compila l'app su una macchina macOS e impacchetta un IPA non firmato.
6. Se l'esecuzione diventa verde, aprila e scorri fino ad Artifacts. Scarica Life2027Biaso-iOS, poi estrai il file Life2027Biaso.ipa dall'archivio scaricato.
7. Se invece l'esecuzione è rossa, apri il passaggio fallito e copia il messaggio (oppure mandane una foto a ChatGPT). Non passare all'installazione finché la compilazione non è riuscita.

GitHub Actions è utilizzabile gratuitamente nei limiti del piano: i repository privati hanno una quota e i runner macOS possono consumarla più rapidamente. Non attivare costi aggiuntivi se vuoi rimanere a zero euro. Controlla Settings > Billing and licensing prima di avviare molte build.
https://docs.github.com/en/billing/managing-billing-for-your-products/managing-billing-for-github-actions/about-billing-for-github-actions
Gli artefatti rimangono disponibili per 7 giorni: conserva il tuo IPA sul PC.

## 4. Installa AltStore Classic su iPhone

Segui la guida ufficiale aggiornata: https://faq.altstore.io/altstore-classic/how-to-install-altstore-windows

1. Installa iTunes dal Microsoft Store (la guida attuale non richiede più iCloud).
2. Scarica AltServer per Windows da https://cdn.altstore.io/file/altstore/altinstaller.zip , estrai e avvia Setup.exe.
3. Cerca AltServer nel menu Start e avvialo come amministratore. Consenti l'accesso alle reti private, se richiesto.
4. Collega l'iPhone sbloccato via USB al PC, autorizza il computer, apri iTunes e accedi al tuo Apple Account. Abilita la sincronizzazione con iPhone via Wi-Fi.
5. Nell'area di notifica di Windows (vicino all'orologio), clicca l'icona AltServer > Install AltStore > il tuo iPhone.
6. Inserisci il tuo Apple Account soltanto nella finestra ufficiale di AltServer. Non scrivere mai password in chat, nel repository o nel codice.
7. Sul telefono vai in Impostazioni > Generali > VPN e gestione dispositivo e autorizza il profilo sviluppatore corrispondente al tuo Apple Account.
8. Se richiesto, attiva Impostazioni > Privacy e sicurezza > Modalità sviluppatore, riavvia e conferma.

## 5. Installa Life 2027

1. Trasferisci Life2027Biaso.ipa sull'app File del tuo iPhone, per esempio tramite un servizio cloud personale o un trasferimento via cavo compatibile.
2. Mantieni AltServer in esecuzione sul PC e il telefono connesso alla stessa rete Wi-Fi (o via USB).
3. Apri AltStore Classic sul telefono, vai in My Apps, premi il + e seleziona il file IPA dall'app File.
4. Attendi che AltStore firmi e installi l'app. Apri Life 2027 dalla schermata Home.

AltStore Classic non richiede un account Apple Developer a pagamento per l'installazione personale; con un account gratuito la firma scade ogni 7 giorni. In My Apps premi Refresh All prima della scadenza con AltServer in esecuzione sul PC. Il rinnovo non richiede di compilare di nuovo il progetto. Non disinstallare l'app per rinnovarla: potresti perdere i dati locali. Prima di ogni reinstallazione esporta un backup.
https://faq.altstore.io/altstore-classic/your-altstore
https://faq.altstore.io/altstore-classic/altserver

## 6. Funzioni

- Oggi: impegni e attività, scorciatoie Fitness e Vinted.
- Calendario: griglia mensile, agenda del giorno, impegni con o senza orario, attività, pubblicazioni e sessioni registrate.
- Fitness: quattro allenamenti personalizzabili, inizialmente con sette esercizi e due serie suggerite. Tocca **Modifica scheda** per aggiungere, eliminare, rinominare e riordinare gli esercizi, impostare serie previste, intervallo di ripetizioni e recupero (2 o 3 minuti), poi **Salva scheda**. Tocca la spunta per completare, la riga per registrare i dati di ciascuna serie; puoi aggiungere/togliere serie e conoscere i carichi dell'ultima sessione registrata. Concludi per archiviare. Le sessioni già iniziate con la vecchia scheda restano nello storico senza modifiche.
- Vinted: inventario, ricavi, margine, costi, pubblicazioni, vendite e spedizioni. È un registro manuale, non invia inserzioni a Vinted.
- Diario: diario giornaliero e note.
- Impostazioni: nome, importazione ed esportazione JSON, collegamento al sito.

Le schede personalizzate vengono salvate sull'iPhone e incluse nel backup JSON dell'app; il sito online potrebbe non interpretare i nuovi campi delle schede, quindi conserva il backup nativo e non usarlo come sincronizzazione automatica.

Le sezioni Obiettivi e Abitudini, Studio, Finanze, Mappe obiettivi e Ruota della vita non compaiono nell'app.

## 7. Dati del sito Biaso e backup

Questa versione è autonoma e funziona offline. Non sincronizza automaticamente le modifiche con il sito o con ChatGPT. Per trasferire i dati:
1. Sul sito Biaso apri Impostazioni > Esporta backup.
2. Copia il JSON nell'app File dell'iPhone.
3. Nell'app nativa apri Impostazioni > Importa backup JSON e seleziona il file. Conferma la sostituzione dell'archivio locale dopo aver letto il riepilogo.
4. Per esportare dall'app, usa Esporta backup JSON e conserva una copia su File. Lo schema è progettato per essere compatibile con il backup del sito; il primo trasferimento va verificato sui dati reali.
5. Prima di importare nell'altra direzione, conserva un backup aggiornato del sito. L'importazione sostituisce l'archivio, non unisce automaticamente due copie modificate separatamente. Non alternare le modifiche tra app e sito senza salvare i backup.

Nel progetto non ci sono dati personali, token o password. Le registrazioni vengono salvate nell'archivio protetto dell'app iPhone. I dati precedenti del sito non vengono cancellati.
