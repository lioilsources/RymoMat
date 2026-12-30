# Screenshoty pro verzi 0.2.0 (dělá MacBook)

Větev `main`, až v ní budou všechny jazyky (větev `feat/more-languages`). Nic neodesílej do
obchodů, jen ulož soubory a otevři PR.

## Příprava
- Packy: stáhni `cs-v1`, `en-v1`, `de-v1`, `es-v1` a `pt-v1.zip` z releasů `lioilsources/rymomat-packs` do `app/assets/packs/`.
- Ukázkové básně piš vlastní, nic z korpusu. Žádné vulgarismy v návrzích na obrázku.
- Zámek jazyka se ukáže, až je uložený aspoň jeden verš (Nastavení → Jazyk rýmů → druhý jazyk).

## Co vyfotit
| Soubor | Obsah | Rozměr |
|---|---|---|
| `store/review/languages.png` | nabídka „Všechny jazyky rýmů“ s cenou | 1320×2868 |
| `store/review/pass.png` | z téže nabídky tlačítko Ol1n Pass, paywall se seznamem appek | 1320×2868 |
| `store/screenshots/cs/01…05` | rozcvička ve Sbírkách, rozepsaná rozcvička s odškrtanými úkoly, editor s lištou rýmů, rýmovník s doklady, výběr jazyka | App Store 1320×2868, Play 1080×1920 |
| `store/screenshots/{en,de,es,pt}/01…05` | totéž v daném jazyce telefonu i rýmů | totéž |

Paywall Passu se ukáže jen v buildu s `RC_IOS_KEY`. Cena se načte, až produkty v App Store Connect
existují: `com.ol1n.rymomat.pack.all` už založený je, `com.ol1n.pass.lifetime.rymomat` zakládá Olin.
`pass.png` potřebuje i repo Pass, přenese si ho session Ol1nPass.
