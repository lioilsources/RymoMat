# Release RymoMat — ruční kroky

Pipeline je z repa Distribution (`release-ios.yml`, `release-android.yml`); release spouští tag
(skill `release-flutter`). Skript neudělá tyto kroky v účtech:

1. **Apple Developer**: App ID `com.ol1n.rymomat` (bez App Group a extension),
   distribuční profil App Store pro `com.ol1n.rymomat`.
2. **App Store Connect**: nová aplikace RymoMat, bundle `com.ol1n.rymomat`, jazyk čeština.
   Privacy Policy URL `https://lioilsources.github.io/RymoMat/privacy.html`,
   Support URL `https://lioilsources.github.io/RymoMat/support.html`,
   Marketing URL `https://olin.now/rymomat`. Privacy: „Data Not Collected“.
3. **Google Play** (firemní účet, rovnou produkce): aplikace `com.ol1n.rymomat`, zásady
   ochrany soukromí = privacy URL výše; Data safety: žádná data se nesbírají ani nesdílejí.
4. **Firebase App Distribution**: Android aplikace `com.ol1n.rymomat`.
5. **Secrets**: `Distribution/scripts/setup-gh-secrets.sh` pro `lioilsources/RymoMat`
   (profil ulož do složky appky RymoMat, jak skript očekává).
6. **Packy v buildu**: `app/assets/packs/{cs,en,de,es,pt}-v1.zip` jsou gitignorované. Release workflowy je
   stahují z releasů `<jazyk>-v1` repa `lioilsources/rymomat-packs` a kontrolují sha256 (krok
   „Fetch rhyme packs“). Nová verze packu: `run/rymo release <jazyk>`, nový release
   v `rymomat-packs`, aktualizovat `catalog.json` tamtéž a sha256 v obou workflowech.
   Lokálně: `cp work/release/*.zip app/assets/packs/`.

## Stav (2026-12-30)

- **Google Play:** verze 0.1.1 je od 24. 12. v produkci. Hodnocení obsahu PEGI 16, protože slovník
  obsahuje vulgarismy. Dostupnost: všechny země kromě pevninské Číny.
- **TestFlight a Firebase:** 0.1.1 ve skupinách Alfa / alfa.
- **App Store:** zatím nevydáno (Apple ID 6838902013).
- **Verze 0.2.0** přinese rozcvičku, další čtyři jazyky (en, de, es, pt) a anonymní statistiky. Před vydáním: formuláře podle
  `store/PRIVACY_ANSWERS.md`, potom secrets `TELEMETRY_KEY` a `TELEMETRY_HOST`, nový název v obchodě
  „Rýmomat: Básníkova rozcvička“.

## Podpisový tým iOS

Team ID se do veřejného repa necommituje. Lokálně ho drží gitignorovaný
`app/ios/Flutter/Team.xcconfig` (`DEVELOPMENT_TEAM = …`), který `Debug.xcconfig` a `Release.xcconfig`
načítají přes `#include?`. CI ho dostává ze secretu `IOS_TEAM_ID`.
