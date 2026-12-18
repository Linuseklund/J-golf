# J.GOLF · 1.0 (1)

## Bygg och signera

1. Hämta hela repot till en Mac med Xcode 26 eller senare. Från repots rot kan du köra `sh ios/prepare.sh` för ett osignerat Release-test av arm64, appresurser och Bluetooth-formatet.
2. Öppna `ios/JGolf.xcodeproj`. Välj target JGolf → Signing & Capabilities → Automatically manage signing och ditt Apple Developer-team.
3. Kontrollera att `se.linuseklund.jgolf` är tillgängligt för teamet. Ändra det vid behov och använd samma Bundle ID i App Store Connect. Skapa apposten om den saknas. Öka Build om nummer 1 redan har använts för version 1.0.
4. Välj JGolf och Any iOS Device (arm64), sedan Product → Archive → Distribute App → App Store Connect → Upload. För externa testare behöver du en distribution som stöder externa tester.
5. När Apple har behandlat bygget, välj TestFlight. Fyll i betabeskrivning, kontaktuppgifter, feedbackadress och granskningsinformation. Kontrollera exportuppgifterna för den slutliga appen. Projektet använder systemets Bluetooth och ingen egen kryptering.
6. Skapa en testgrupp. Använd intern grupp för behöriga App Store Connect-användare eller extern grupp för vänner. Skicka första externa bygget till TestFlight-granskning. Bjud in de fyra spelarna efter godkännande.

## Betabeskrivning

Spela 18 hål på tre banor med upp till fyra iPhones i närheten. Dela namn och resultat över Bluetooth. Håll mobilen liggande och appen öppen. På kartan väljer du riktning och målkraft. Tryck Starta och tryck igen för att slå. Ingen inloggning krävs.

## Vad ska testas?

- Installera samma bygge på fyra iPhones. Aktivera Bluetooth, tillåt åtkomst i J.GOLF och välj fyra olika smeknamn. Ingen parkoppling i Inställningar behövs.
- A väljer bana och skapar ett Bluetooth-rum. B, C och D skriver koden. Vänta tills alla fyra namn syns på värdens telefon. Värden trycker Starta för alla. Alla ska se samma bana och hål 1.
- Slå samtidigt på fyra mobiler. Öppna rumsraden och jämför spelarnamn, slag och antal klara hål inom några sekunder. Alla spelar i egen takt. Andras svingar strömmas inte.
- Prova att stänga av Bluetooth på en gäst i tio sekunder och slå på igen. Kontrollera att resultatet synkas utan dubbletter. Lämna värdens app öppen. Efter ungefär 25 sekunder utan kontakt kan en frånkopplad gäst försvinna från listan tills den återansluter.
- Testa även felaktig kod, dubbla namn och nekad Bluetooth-behörighet. Testa utan wifi och mobildata när alla fått appen.
- Slutför alla 18 hål. Jämför vinnare och totalsumma på alla telefoner innan någon lämnar rummet. Notera iPhone-modell, iOS-version, hålnummer och vem som var värd vid eventuella problem.

## Beta App Review notes

No login is required. To test solo, enter a nickname and tap “Spela själv”. For Bluetooth multiplayer, keep two to four nearby iPhones in the foreground with Bluetooth enabled. Choose distinct nicknames. Tap “Skapa Bluetooth-rum” on one device, enter the displayed six-character code on the others and tap “Anslut via Bluetooth”. The host taps “Starta för alla”. The app shares local scorecards over Bluetooth. The room code selects a nearby session and is not an account credential. No public leaderboard is used by this iOS build.
