# Odpovědi do formulářů pro build s anonymními statistikami

Platí od verze 0.2.0, první s `ol1n_telemetry`. Sedí s `docs/telemetry.md`, `docs/privacy.html`
a `app/ios/Runner/PrivacyInfo.xcprivacy`.

Pořadí: privacy stránka → formuláře → klíč v secrets → vydání. Build bez klíče neposílá nic,
do té doby platí dosavadní odpověď „žádná data“.

## App Store Connect → App Privacy

| Typ | Propojeno s uživatelem | Sledování | Účel |
|---|---|---|---|
| Usage Data → Product Interaction | ne | ne | Analytics |
| Location → Coarse Location | ne | ne | Analytics |

Coarse Location: příjemce ukládá jen zemi připojení, nikdy IP adresu. Nic dalšího se nesbírá.

## Google Play → Zabezpečení údajů

- Sbírá aplikace data: ano. Sdílí je s třetími stranami: ne. Šifrováno při přenosu: ano.
- App activity → App interactions: sbíráno, volitelné (vypínač), účel Analytics.
- Location → Approximate location: sbíráno, volitelné, účel Analytics.
- Smazání na žádost: nejde, záznamy nemají identifikátor a po 12 měsících se mažou.
