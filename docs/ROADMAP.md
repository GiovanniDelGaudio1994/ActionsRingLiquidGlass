# Roadmap

- [x] UI Flutter con otto azioni radiali
- [x] Layout v0.3.0 ricostruito sul concept ufficiale con otto spicchi CustomPainter e scaffale interattivo
- [x] v0.3.3: lenti smussate, riflessi, sfondo vettoriale e logo centrale
- [x] v0.3.4: Ring corretto a otto settori concentrici, label interne, pannello e fascia dispositivi riallineati
- [x] v0.3.5: settori ClipPath separati e allineamento ring/pannello
- [ ] Confronto visivo v0.3.5 sul Mac e calibrazione finale del concept
- [x] Scorciatoia globale da provare su macOS
- [x] Documentazione didattica e licenza AGPLv3
- [ ] Foto autentiche dei mouse con licenze di distribuzione verificate
- [ ] Overlay autonomo accanto al puntatore
- [ ] Rilevamento HID affidabile del MX Master 2S e del trackpad K304
- [x] Profili con ordine delle azioni indipendente e preferenze persistenti
- [x] Sezioni navigabili per Actions, Profiles, Devices, Appearance e Settings
- [x] Sostituzione dei pulsanti finestra fittizi con quelli di macOS
- [x] Prima scansione HID nominale su macOS (sperimentale)
- [ ] Rilevamento HID completo e affidabile di tutti i modelli
- [ ] Test macOS dell'attuale commit
- [ ] Build e test Windows/Linux
- [ ] Gesture Engine e feedback visivo/sonoro

- [x] v0.3.6: immagini mouse trasparenti offline e ombre di appoggio dedicate
- [ ] Sostituire le illustrazioni con rendering 3D indipendenti e verificati per ciascun modello

- [x] v0.4.0 Preview: overlay compatto con finestra trasparente, animazione di comparsa e riutilizzo del Ring interattivo
- [x] Modalità discreta con hotkey globale e ripristino delle dimensioni della dashboard
- [ ] Verifica su Mac reale del click rotella mappato a Ctrl + Option + G, focus, trasparenza e fullscreen
- [ ] Opzione di comparsa vicino al cursore anziché al centro

- [x] v0.4.1: hover, pressed, selezione per settore con rilievo glass e anteprima nel centro
- [x] Test UI di tap geometrico e hover (verifica CI in corso)
- [ ] Test visivo di 3D Glass e latenza sull'overlay reale macOS
- [ ] Materiali 3D avanzati e audio click opzionale

- [x] v0.4.2: riflesso speculare che segue il puntatore, profondità hover rivista e animazione rispettosa di Reduced Motion
- [x] Test di interazione per movimento ripetuto e uscita dal Ring
- [ ] Prova grafica e prestazionale macOS v0.4.2 con overlay trasparente

- [x] v0.4.3: apertura sequenziale degli otto settori (dal centro), dissolvenza e chiusura invertita
- [x] Ignora selezioni mentre l'overlay si sta aprendo; preserva click e riflessi della v0.4.2
- [x] Test Flutter su ingresso/azione dopo apertura e analisi statica superati
- [ ] Test delle animazioni e della chiusura fluttuante su macOS con pulsante mouse mappato
