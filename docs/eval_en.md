# Evaluace packu `en`

Generuje `rymo eval en` (`packages/rymo_core/bin/eval_en.dart`). 48936 nabízených slov, výslovnost pro 117748, 20.4 MB.

## 1. Odhad výslovnosti neznámého slova

2 000 slov vyřazených z lexikonu, odhad podle psané přípony:

- celý rým (`f2`): **47.6 %**
- poslední slabika (`f1`): **84.3 %**
- počet slabik: **76.5 %**

Chyby, výběr: licensing (ensiN místo YsunsiN), leveraged (evriJd místo IvRiJd), characters (iNktRz místo AruktRz), quarters (edkwOrtRz místo OrtRz), groceries (abRIz místo osRIz), tyres (erz místo YRz), sometimes (YftYmz místo Ymz), psychiatrist (Yutrist místo Yutrust), geddes (Edz místo edus), decedent (esidunt místo Idunt), emil (il místo Il), domestics (astiks místo estiks), guardians (EdIunz místo ardIunz), burglar (ar místo RglR), cessna (isnu místo esnu), deo (adIo místo Io), helms (ilhelmz místo elmz), bungalows (ASfloz místo uNguloz), nicked (Anikt místo ikt), walk (OrwOk místo Ok), cases (UkkEsiz místo Esuz), whistling (isuliN místo isliN), rollie (alI místo olI), rulers (OlRz místo VlRz), lincoln (Abiln místo iNkun).

## 2. Latence `suggest` (1 000 náhodných slov)

p50 0.43 ms, p95 0.89 ms, max 2.16 ms.
Slov bez jediného návrhu: 113 / 1000.

## 3. Vzorek k ruční kontrole

- **past**: surpassed, last, hast, fast, cast, vast, blast, mast
- **dave**: grave, gave, save, wave, brave, slave, cave, crave
- **prime**: crime, rhyme, rime, grime, time, sublime, climb, chime
- **pages**: ages, wages, stages, gauges, enrages, outrageous, courageous, contagious
- **trumpets**: 
- **thine**: mine, fine, wine, divine, shine, line, sign, pine
- **whereby**: i, high, sky, eye, try, die, lie, cry
- **utterly**: we, me, he, be, see, thee, sea, free
- **stage**: age, rage, page, sage, cage, engage, wage, assuage
- **glitter**: bitter, fitter, litter, twitter, critter, aglitter, transmitter, ritter
- **spell**: dispel, compel, impel, well, tell, hell, fell, dwell
- **stopping**: shopping, dropping, wapping, whopping, copping, topping, popping, chopping
- **else**: bells, tells, dwells, swells, shells, smells, spells, cells
- **larger**: charger, forger, torture, archer, departure
- **valiant**: 
- **scarlet**: harlot, charlotte, charlot, starlet
- **convinced**: winced, evinced, unconvinced, minced
- **regret**: fret, get, let, yet, set, forget, met, bet
- **murmurs**: burners, learners
- **hills**: fills, ills, thrills, pills, kills, wills, bills, chills
