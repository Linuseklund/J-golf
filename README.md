# J.GOLF

18 hål för 1–4 spelare. Öppna spelet i mobilen, välj ett smeknamn och dela rumskoden. Gemensam topplista efter 18 hål.

Webbversionen använder api/play.js som proxy till en separat Worker med R2-lagring. Worker-koden finns i worker.mjs. Spelarnamn är smeknamn utan lösenord. Resultaten rapporteras av klienterna.

## iPhone och Bluetooth

Separat iOS-prototyp. Kräver Mac, Xcode och XcodeGen. Kör `sh ios/prepare.sh`, öppna ios/JGolf.xcodeproj och välj ditt team under Signing & Capabilities. Installera på iPhone med Xcode. Koden är ännu inte kompilerad eller validerad på enheter.

En telefon skapar rummet och upp till tre andra anger samma kod i appen. Håll alla appar öppna med Bluetooth aktiverat och testa återanslutning och fulla rum innan distribution. Bluetooth-läget delar enbart resultat lokalt och kräver ingen server. Rumskoden är till för att hitta rätt värd, inte autentisering.
