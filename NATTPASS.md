# J.GOLF • Torekov i kvällsljus

Arbeta självständigt som spelutvecklare, golfbanedesigner och testare i det här befintliga projektet. Målet är att en medlem i Torekovs GK ska känna igen sig redan från tee och kunna välja samma spellinje som på plats. Leverera en spelbar förbättring till iPhone i liggande läge. Arbeta tills kriterierna är uppfyllda eller senast 07.00 nästa morgon lokal tid. Avsluta tidigare om uppgiften är klar. Kontrollera tiden mellan etapperna. Vänta inte på att jag ska skriva ”fortsätt”.

## Börja säkert

Läs projektanvisningar, README, index.html, worker.mjs, api/play.js och ios. Kontrollera git status och att startversionen innehåller torekov och kurs-ID 4. Om den saknas, hämta origin/codex/torekov i ett separat worktree utan att ändra användarens filer. I en uppackad ZIP med rätt kod kan du arbeta direkt i kopian. Spara tydliga lokala delresultat. Ingen publicering, push, betalning, ändring av konton, signering eller TestFlight-uppladdning. Använd lokala testdata. Om något kräver tillstånd, fortsätt med alla oberoende delar.

## 1. Få banan rätt

Starta lokalt, ta jämförbara bilder före och efter och dokumentera nuläget. Utgå från https://www.togk.se/banstatus och https://www.togk.se/slope samt översikten på https://www.golfisverige.com/klubb/torekovs-golfklubb/. Sök öppna geodata med tydliga användningsvillkor för tee, green, fairway, bunkrar, vatten, höjd och kust. Dokumentera källor, licenser, avvikelser och osäkerhet per hål. Skapa egen grafik. Importera inga skyddade kartbilder. Om en källa är otillgänglig, förfina det som kan beläggas med andra källor och markera uppskattningar.

Behåll tee 53 som standard. Kontrollvärden för hål 1–18 enligt klubbens banguide vid projektstart:

- Meter 477, 378, 144, 334, 248, 464, 151, 296, 324, 135, 128, 473, 300, 316, 332, 343, 324, 146.
- Par 5, 4, 3, 4, 4, 5, 3, 4, 4, 3, 3, 5, 4, 4, 4, 4, 4, 3.
- Totalt 5 313 m, par 70. Klubben anger 146 m på 18, en sekundär källa anger 145.

Ersätt först den förenklade kusten till höger på varje hål med en sammanhängande kustlinje och korrekt orientering för respektive tee. Använd ett gemensamt koordinatsystem i meter. Låt samma data styra kartan, 3D-vyn, bollens underlag, pliktgränser och studs. Håll isär uppmätt spellängd längs dogleg och fågelvägen till flaggan. Kontrollera alla 18 hål från tee, landningszon och green.

Prioritera den delvis blinda högersvängen på 4, enbuskar och svackor på 5, bäcken framför green på 8, fårhagen mellan 8 och 10, upphöjda greenen på 10, platåerna och vattnet på 12, stora högra bunkern på 16 och avslutningen på 18 med sidvind och främre bunkrar. Rita stengärdsgårdarna i 3D med rätt gränser. Kontrollera att en boll som passerar över ett hinder och landar säkert är i spel. Förbättra de mest osäkra hålen först.

## 2. Gör rundan tydlig och rolig

Behåll J.GOLF:s svenska gränssnitt, översikt, sikte, vy bakom spelaren och två tryck för start och kraft. Låt spelaren läsa vinden och se flaggan före slaget. Gör svingens viktöverföring trovärdig och synka bollstart och träffljud med klubbans kontakt. Följ bollen mjukt genom flykt, studs och rull. Låt puttar följa greenens lutning utan vind. Skapa en gemensam havsvind som räknas om efter hålets riktning och är lika för alla i en match. Gör ruff, sand, kortklippt gräs och hav läsbara i lågt kvällsljus. Håll kontroller utanför skärmutskärningen.

## 3. Bevisa att det fungerar

Kör tester efter varje större ändring, rätta fel och testa igen. Verifiera ett helt varv med simulerade slag, plikt, putt, avbruten runda, återupptagning, repris och scorekort. Testa byte mellan samtliga banor. Kontrollera att par ger E och att resultat aldrig blandas mellan banor. Behåll ID 3 för Original och 4 för Torekov. Testa Worker med lokal lagring och äldre server utan stöd för 4. Bevara spärren mot felaktig uppladdning. Testa rum för 1–4 spelare lokalt och kontrollera Bluetooth-koder i iOS.

Kör i WebKit och Chromium om tillgängliga, inklusive 667×375 och 852×393, med WebGL och reservrendering. Granska skärmbilder, konsolloggar, bildtider och minne över 18 hål. Sikta på 60 fps, prioritera stabila 30 vid låg kapacitet. Bygg för iOS-simulator utan signering om Xcode finns. Skilj simulatortest från fysisk iPhone och verklig Bluetooth. Påstå bara det du har mätt.

Skriv en kort MORGONRAPPORT.md på svenska med lokal startinstruktion, ändringar, före- och efterbilder för hål 4, 8, 12 och 18, testresultat, kvarvarande uppskattningar samt vad som återstår inför publicering. Lämna spelet lokalt körbart. Om tiden blir knapp, prioritera en komplett fungerande runda och rapporten före extra effekter.
