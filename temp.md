# Fra det gendannede ark til ét redigerbart ejendomsark

## 1. Start i en kopi

1. Åbn den gendannede arbejdsbog. Vælg **Filer → Gem som**, giv kopien et nyt navn, og vælg **Excel-projektmappe med aktiverede makroer (*.xlsm)**. Fortsæt i kopien.
2. Klik på et af numrene på fanen **bfe-numre**. Under **Tabeldesign → Tabelnavn** skal der stå `BFE_liste`, og kolonnen skal hedde **BFE**.
3. Klik på fanen **Ejendomme**. Her skal du kunne se registerresultatet med **BFE**, **Adresse**, **Anvendelse (BBR)**, **Antal opførte bygninger**, **Antal opførte anlæg** og **Bemærkning**. Hvis startbilledet afviger, så stop her og afklar navnene, før du omdøber noget.

Har du skrevet egne oplysninger på det gamle **Ejendomme**, så kopiér BFE-numrene sammen med de oplysninger til et midlertidigt ark som værdier, før du opdaterer. Det giver dig en kopi med den oprindelige sammenhæng mellem BFE og note.

## 2. Omdøb i denne rækkefølge

| Trin | Klik her | Gør dette |
|---|---|---|
| 1 | Arkfanen **Ejendomme** nederst | Dobbeltklik på fanen, skriv **Registerdata**, og tryk Enter. Forespørgslen indlæser allerede sit resultat her. |
| 2 | En datacelle i resultattabellen på **Registerdata** | Vælg **Tabeldesign → Tabelnavn**, skriv `BBR_Ejendomme`, og tryk Enter. |
| 3 | Arkfanen **bfe-numre** nederst | Dobbeltklik på fanen, skriv **Ejendomme**, og tryk Enter. Tabellen på dette ark skal fortsat hedde `BFE_liste`. |

Alle fem forespørgsler kan bruges med deres eksisterende M-kode. Hele omdøbningen foregår i arkfanerne og under **Tabeldesign**.

## 3. Tilføj kolonnerne på det nye Ejendomme

Udvid den almindelige tabel **BFE_liste** på **Ejendomme** med disse fem overskrifter. Hvis **BFE** er den eneste kolonne, og **B1:F1** er ledige, kan du kopiere hele linjen og indsætte den i **B1**:

```text
Adresse	Anvendelse (BBR)	Antal opførte bygninger	Antal opførte anlæg	Bemærkning
```

Er der allerede kolonner med egne oplysninger, så tilføj kun de manglende registeroverskrifter i ledige kolonner i tabellen. Tjek under **Tabeldesign → Tilpas tabelstørrelse**, at hele området med BFE, registerfelter og manuelle kolonner er med. Der skal være én række pr. BFE.

Brug fx **Egen note** til håndskrevne kommentarer. **Bemærkning** er et af de felter, knappen udfylder. Har du gemt gamle noter i trin 1, så overfør dem til de tilsvarende BFE-numre på det nye **Ejendomme**.

## 4. Tilføj opdateringsknappen

Følg dette trin i Excel til Windows, når VBA-kørsel er godkendt til arbejdsbogen.

1. Åbn [OpdaterEjendomme.bas](windows/OpdaterEjendomme.bas) på GitHub, og vælg **Download raw file**.
2. Tryk **Alt+F11** i Excel. Markér projektet for din nye **.xlsm**-kopi. Hvis modulet **Ejendomsopdatering** med makroen **OpdaterEjendomme** allerede findes i kopien, så gå til næste punkt. Ellers vælg **Filer → Importér fil**, og vælg den hentede fil.
3. Gå tilbage til **Ejendomme**. Vælg **Indsæt → Figurer**, indsæt en figur, og skriv **Opdatér ejendomme** på den. Højreklik på figuren, vælg **Tildel makro**, og vælg **OpdaterEjendomme** fra din **.xlsm**-kopi. Gem.

## 5. Afprøv før overdragelse

Skriv en prøvenote ved et kendt BFE i en manuel kolonne på **Ejendomme**. Sortér hele tabellen via en kolonneoverskrift, og klik **Opdatér ejendomme**. Når Excel melder, at ejendommene er opdateret, så find det samme BFE på begge ark. Tjek, at de fem registerfelter svarer til værdierne på **Registerdata**, og at prøvenoten stadig står ved det rigtige BFE på **Ejendomme**. Fjern prøvenoten og gem. **Registerdata** kan derefter skjules.

**Når klienten tilføjer en ejendom**

Tilføj et nyt BFE og de manuelle oplysninger i en ny tabelrække på **Ejendomme**. Klik **Opdatér ejendomme**. Knappen henter data og skriver de fem felter tilbage efter BFE. **Data → Opdater alle** alene udfører kun forespørgselsdelen.
