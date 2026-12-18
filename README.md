# J.GOLF

Tre banor med 18 hål vardera för 1–4 spelare. Öppna spelet i mobilen, välj ett smeknamn och dela rumskoden. Varje bana har en egen topplista. Tryck på kartan för att välja landningsplats. Håll telefonen i liggande läge. Växla till slagvy, dra i sidled för att finjustera och tryck Starta. Tryck igen när nålen når önskad kraft. WebGL används när det finns stöd, med mjukvarurendering som reserv. Repris påverkar inte resultatet.

Webbversionen använder api/play.js som proxy till en separat Worker med R2-lagring. Worker-koden finns i worker.mjs. Spelarnamn är smeknamn utan lösenord. Resultaten rapporteras av klienterna.

## iPhone och TestFlight

Öppna ios/JGolf.xcodeproj direkt i Xcode. Se [TestFlight och fyrspelartest](ios/TESTFLIGHT.md). Webbläsare ansluter via internet. Den separata iOS-appen använder Bluetooth för att synkronisera namn och scorekort lokalt.
