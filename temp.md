# Forbind forespørgslerne til BFE-kolonnen i Ejendomme

## Kontrollér input og output i Excel

1. Åbn klientarket **Ejendomme**, og klik på et BFE-nummer. Under **Tabeldesign → Tabelnavn** skal den almindelige, redigerbare Excel-tabel hedde `BFE_liste`. Kolonnens overskrift skal være **BFE**. Medtag de manuelle kolonner i den samme tabel, så de følger ejendommen ved sortering.
2. Åbn **Data → Forespørgsler og forbindelser**. Resultatet fra forespørgslen **Ejendomme** skal ligge i sin egen tabel `BBR_Ejendomme` på hjælpearket **Registerdata**. Hjælpearket kan være skjult.
3. Hvis mastertabellen og resultattabellen allerede har de navne og placeringer, er referencerne på plads. Gå direkte til prøven nedenfor.

**Hvis du stadig bruger den oprindelige opsætning** Gem en kopi. Omdøb fanen med det nuværende forespørgselsresultat fra **Ejendomme** til **Registerdata**, og giv resultattabellen navnet `BBR_Ejendomme`. Omdøb fanen **bfe-numre** til **Ejendomme**, og behold tabelnavnet `BFE_liste`. Behold alle forespørgselsnavne. Har du allerede skrevet manuelle oplysninger på det gamle resultatark, så overfør dem til den almindelige tabel **efter BFE** inden næste opdatering. Har du derimod allerede en særskilt redigerbar ejendomstabel, så brug den som master. Flyt først navnet `BFE_liste` fra den gamle inputtabel, hvis det er optaget.

## Sådan hænger de fem forespørgsler sammen

| Forespørgsel | Læser fra | Hvad du skal kontrollere |
|---|---|---|
| BFEopslag | `BFE_liste`, kolonnen `BFE` | Her vælger den, hvilke ejendomme der skal slås op. |
| Ejendomme | BFEopslag | Indlæs resultatet på **Registerdata**. |
| Bygninger | BFEopslag | Behold eksisterende reference og detaljeark. |
| Tekniske anlæg | BFEopslag | Behold eksisterende reference og detaljeark. |
| Optælling | BFEopslag | Behold eksisterende reference og kontrolark. |

I **BFEopslag → Avanceret editor** finder du denne kildelinje. Den bruger tabellens navn. Lidt længere nede læser `Kilde[BFE]` kolonnen.

```powerquery
Kilde = Excel.CurrentWorkbook(){[Name = "BFE_liste"]}[Content],
```

## Prøv én ejendomsrække

På **Ejendomme** skal de fem automatiske kolonner hedde **Adresse**, **Anvendelse (BBR)**, **Antal opførte bygninger**, **Antal opførte anlæg** og **Bemærkning**. Brug en anden overskrift til klientens egne noter.

Tilføj et nyt BFE og en manuel note i én tabelrække. Klik **Opdatér ejendomme**. Knappen opdaterer ejendomsforespørgslen, finder rækken efter BFE og skriver de fem felter tilbage. Kontrollér efter sortering, at noten og registeroplysningerne tilhører samme BFE. **Data → Opdater alle** opdaterer forespørgslerne. Tilbageskrivningen på klientarket sker ved brug af knappen.

**Hvis knappen mangler:** I en godkendt makroaktiveret arbejdskopi (`.xlsm`) hentes [OpdaterEjendomme.bas](windows/OpdaterEjendomme.bas). Tryk **Alt+F11**, markér arbejdsbogens projekt, og vælg **Filer → Importér fil**. Indsæt en figur på **Ejendomme**, og vælg **Tildel makro → OpdaterEjendomme**. Makroen bruger ark- og tabelnavnene i trin 1 og 2.
