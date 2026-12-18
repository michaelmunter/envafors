# Vis snerydning og grøn vedligeholdelse direkte i Ejendomme

## Klargør det eksisterende samkørselsark én gang

Klik i den almindelige Excel-tabel med lokationer og godkendte match. Find **Tabelnavn** under **Tabeldesign**. I formlerne nedenfor hedder tabellen `DriftMatch`. Erstat navnet med dit eget, hvis det er anderledes. Formlerne passer til dansk Excel 365 eller Excel 2021 og nyere.

Brug tre felter fra tabellen. Har de allerede andre overskrifter, kan du rette kolonnenavnene i formlerne.

| Felt | Indhold |
|---|---|
| Valgt BFE | Det bekræftede BFE gemt som værdi. Et uafklaret match står tomt. |
| Kategori | `Sne` eller `Grøn`. Har du allerede en kildekolonne, der entydigt angiver listen, kan du bruge den og dens to værdier direkte i formlerne. |
| Beskrivelse | Ydelsen sammen med området, fx »Snerydning af indkørsel«. Brug den eksisterende tekst, hvis den allerede dækker begge dele. |

Har du allerede **Opgave** og **Område** i to kolonner, kan **Beskrivelse** udfyldes med én tabelformel:

```excel
=HVIS([@Opgave]="";"Ydelse ikke angivet";[@Opgave])&" – "&HVIS([@Område]="";"område ikke angivet";[@Område])
```

## Sæt to beregnede kolonner i Ejendomme

Klik i yderste højre kolonne i selve tabellen på **Ejendomme**, og indsæt to **tabelkolonner til højre**. Indsæt hver formel i den første datacelle under den tilhørende overskrift. Excel udfylder tabelkolonnen. Slå **Ombryd tekst** til, så flere opgaver kan læses på hver sin linje.

**Vintervedligeholdelse**

```excel
=HVIS([@BFE]="";"";TEKST.KOMBINER(TEGN(10);SAND;FILTRER(HVIS(DriftMatch[Beskrivelse]="";"Beskrivelse mangler";DriftMatch[Beskrivelse]);((DriftMatch[Valgt BFE]&"")=([@BFE]&""))*(DriftMatch[Kategori]="Sne");"Uafklaret")))
```

**Grøn vedligeholdelse**

```excel
=HVIS([@BFE]="";"";TEKST.KOMBINER(TEGN(10);SAND;FILTRER(HVIS(DriftMatch[Beskrivelse]="";"Beskrivelse mangler";DriftMatch[Beskrivelse]);((DriftMatch[Valgt BFE]&"")=([@BFE]&""))*(DriftMatch[Kategori]="Grøn");"Uafklaret")))
```

Et tomt match vises som **Uafklaret**. Et dokumenteret fravalg kan stå som **Nej** i kildens beskrivelse. Flere match på samme ejendom vises i samme celle. De oprindelige kilderækker kan stadig findes i samkørselsarket.

## Tjek før overdragelse

Vælg en ejendom med en kendt opgave. Kør **Data → Opdater alle**, og kontrollér, at den samme beskrivelse stadig står ved dens BFE, og at begge formelkolonner er udfyldt helt ned. Når en beskrivelse eller et godkendt BFE senere ændres i samkørselstabellen, følger visningen med ved Excels normale genberegning.

Hvis lokationerne blev kopieret som værdier fra XLS-filerne, skal nye eller ændrede kilderækker stadig ind i samkørselsarket. Ved løbende import knyttes godkendelserne til kildens faste lokations-ID. Gennemgå nye lokationer og lokationer, hvor området er ændret. Hver rettelse foretages ét sted.
