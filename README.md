# Noor — jouw dag, geloof, voeding, geld en focus in één iOS-app

Noor is een native SwiftUI-app voor iOS 17 en nieuwer. De app werkt zonder account en bewaart je gegevens alleen op je toestel.

## Schermen

- **Vandaag** — begroeting, gebedstijden met aftellen naar het volgende gebed, gym-regel, dagdoelen (calorieën, geld, taken, stappen), Quran-voortgang en je planning van vandaag.
- **Planning** — taken per dag met tijd, duur, categorie en notitie. Weekstrip voor de komende 7 dagen, voortgangsring en verwijderen.
- **Voeding** — calorieën en eiwit per dag, maaltijden (ontbijt, lunch, diner, snack), 7-daagse grafiek en dagdoel.
- **Geld** — transacties per maand, saldo, inkomsten, uitgaven, maandbudget en uitgaven per categorie.
- **Focus** — focustimer met presets, pauzeren, geschiedenis, app-blokkade en de gym-regel.
- **Quran** — 114 surahs, Arabische tekst (Uthmani) en Nederlandse vertaling (Leemhuis), ayah voor ayah. Je kunt ayat als gelezen markeren en verder lezen waar je bleef. Surah Al-Fatiha staat als offline fallback in de app.
- **Instellingen** — naam, doelen, gebedberekeningsmethode, Apple Health en info over de blokkade.

## Gym-regel

Sla je gym over via **Vandaag → Geskipt**, dan geldt de regel tot 23:59:

- Je sociale apps gaan op slot, behalve WhatsApp (laat WhatsApp weg uit je selectie).
- Je krijgt een melding om 23:59.
- Meld je dezelfde dag alsnog **Gym gedaan**, dan vervalt de blokkade direct.

De app kan op iOS geen andere apps zelf sluiten. Dat mag Apple niet toe. De blokkade werkt via Apple's **Screen Time API**: de app zet een shield op de apps die jij in de systeem-picker kiest. De apps verdwijnen niet van je home screen, maar je kunt ze niet normaal openen zolang het shield actief is.

## Openen in Xcode

1. Open `Noor.xcodeproj` in **Xcode 16 of nieuwer** op een Mac.
2. Kies een iPhone-simulator en druk op **Run**.
3. Voor een echt toestel: kies je team bij **Signing & Capabilities** en pas eventueel de bundle ID `com.noor.daily` aan naar iets van jou. Zet HealthKit aan als Xcode daarom vraagt.

De app heeft geen externe packages nodig. De eerste keer vraagt iOS om toestemming voor locatie en meldingen. Apple Health koppel je door op de stappentegel in **Vandaag** of in **Instellingen** te tikken.

## IPA maken zonder Mac (GitHub Actions)

Het project bevat een bouwscript: `.github/workflows/build-ipa.yml`. GitHub bouwt de IPA dan op een gratis macOS-builder.

1. Maak een GitHub-account en maak een nieuw (leeg) repository.
2. Upload deze projectmap naar het repository, op de branch `main`. Bijvoorbeeld met GitHub Desktop of:
   `git remote add origin https://github.com/JOUWNAAM/noor.git && git push -u origin main`.
3. Open op GitHub het tab **Actions** → **Build IPA** → **Run workflow**. Wachten duurt een paar minuten.
4. Open de groene run en download onderaan bij **Artifacts** het bestand `Noor-ipa` (een zip). Daarin zit `Noor-unsigned.ipa`.
5. Zet de IPA op je iPhone met een Windows- of Linux-pc. Gebruik bijvoorbeeld [Sideloadly](https://sideloadly.io) of AltStore en log in met je eigen (gratis) Apple ID. Sideloadly ondertekent de IPA dan voor jouw toestel.

Let op:

- Deze IPA is **niet ondertekend**. Hij is niet direct te installeren; je hebt een tool zoals Sideloadly nodig.
- Het app-icoon wordt tijdens de build gemaakt met `scripts/make_icon.py` (Pillow). Daarom staat `AppIcon.png` niet in het repository.
- Met een gratis Apple ID werkt de app 7 dagen. Daarna moet je opnieuw ondertekenen.
- De app-blokkade staat in deze build uit (zie hieronder). Voor de blokkade en een ondertekende IPA heb je een betaald Apple Developer Program-account en een Family Controls-goedkeuring nodig.
- Je iPhone moet de optie **Developer Mode** aan hebben (Instellingen → Privacy en beveiliging → Ontwikkelaarsmodus).

## Echte app-blokkade aanzetten

De blokkade staat **standaard uit** in deze build. Daardoor bouwt en draait de app zonder speciale Apple-goedkeuring. De focustimer en de gym-regel werken dan wel, maar andere apps worden nog niet afgeschermd.

Zo zet je de blokkade aan:

1. Apple laat de Screen Time API alleen toe met de **Family Controls**-toestemming. Vraag die aan via [Apple's aanvraagformulier](https://developer.apple.com/contact/request/family-controls-distribution). Dit kan alleen met een Apple Developer Program-account.
2. Open in Xcode de target **Noor** → **Build Settings**.
3. Voeg bij **Swift Compiler – Custom Flags → Active Compilation Conditions** voor zowel Debug als Release de waarde `SCREEN_TIME_ENABLED` toe. Bijvoorbeeld: `DEBUG SCREEN_TIME_ENABLED`.
4. Zet **Code Signing Entitlements** op `Config/Noor-ScreenTime.entitlements`. Dit bestand bevat HealthKit en Family Controls.
5. Zorg dat je App ID de capabilities **HealthKit** en **Family Controls** heeft. Kies je eigen team.
6. Run de app op een echt toestel. Ga naar **Focus → Kies sociale apps**, geef toestemming en kies al je sociale apps behalve WhatsApp.

Na het kiezen van de apps geldt:

- Tijdens een lopende focussessie zijn de gekozen apps afgeschermd.
- Na een gemiste gymdag blijven ze afgeschermd tot 23:59.
- Zodra de tijd om is of de sessie klaar is, krijg je een melding. **Open Noor daarna** om het shield te laten opheffen. Het shield wordt namelijk door de app zelf gezet en weer weggehaald; zonder DeviceActivity-extensie heft iOS het niet zelf op als Noor dicht blijft. Voor automatisch opheffen is een extra extensie-target nodig.

Meer uitleg van Apple: [Family Controls entitlement](https://developer.apple.com/documentation/familycontrols/requesting-the-family-controls-entitlement).

## Wat je nog moet weten

- **Stappen:** de wens "100 stappen" is uitgevoerd als een dagdoel van **10.000 stappen**. Je past dit aan in Instellingen. De stappen komen uit Apple Health en zijn optioneel.
- **"1 min apps open blijven":** iOS staat een app niet toe om te zien welke app je opent of om die na een minuut te sluiten. De focustimer en de Screen Time-blokkade zijn de manier waarop dit binnen de regels van iOS kan.
- **Gebedstijden:** komen van [api.aladhan.com](https://aladhan.com/prayer-times-api) op basis van je locatie. Is er geen locatie, dan rekent Noor met Amsterdam. De methode kies je in Instellingen.
- **Quran:** tekst en vertaling komen van [api.alquran.cloud](https://alquran.cloud/api) (`quran-uthmani` en `nl.leemhuis`). Je hebt internet nodig, behalve voor Al-Fatiha.
- **Dagwissel:** `versesReadToday` wordt de volgende dag automatisch op 0 gezet zodra je de app opent.

## Projectstructuur

```
Noor.xcodeproj/          Xcode-project (Xcode 16, gesynchroniseerde map)
Config/                  Entitlements (HealthKit; optioneel Family Controls)
Noor/
  NoorApp.swift          App-entry en dependency-injectie
  Models/                Datamodellen, formaathelpers, opgeslagen staat
  Store/                 AppStore: lokale opslag en alle wijzigingen
  Services/              Gebedstijden, Quran, locatie, Health, meldingen, schermtijd, focustimer
  Theme/                 Kleuren, kaarten, knoppen, ringen en kleine componenten
  Views/                 Today, Planner, Nutrition, Money, Focus, Quran, Settings
  Assets.xcassets/       App-icoon en accentkleur
scripts/make_icon.py     Tekent het app-icoon (Pillow)
.github/workflows/       GitHub Actions-build voor de IPA
```

## Status

De Swift-bestanden zijn gecontroleerd met de Swift 6.0.3-compiler (`-parse`) en alle XML/JSON-projectbestanden zijn gevalideerd. Er is in deze omgeving geen macOS of Xcode beschikbaar, dus de app is nog niet gecompileerd of op een simulator getest. De eerste echte build gebeurt via de GitHub Actions-workflow.
