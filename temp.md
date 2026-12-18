# Ét ejendomsark med faste værdier

## Afslut samkørslen med bilagene

1. Gem en arbejdskopi. Kontrollér de godkendte BFE-match og resterende uafklarede lokationer. Saml hver ydelse med det område, den gælder for. [Engangsformler til samkørslen](windows/README.md#formler-til-vedligeholdelse)
2. Overfør **Vintervedligeholdelse** og **Grøn vedligeholdelse** til klientens ejendomsrækker efter BFE. Hvis de to kolonner allerede indeholder formler dér, så sørg for, at beregningen er færdig. Kopiér begge kolonners dataceller og vælg **Indsæt speciel → Værdier** samme sted.
3. Afprøv en kopi af leverancen uden samkørselsarket. Kontrollér især et BFE med flere områder og et uden bekræftet match. Herefter redigerer klienten begge felter direkte i **Ejendomme**.

## Tilføj knappen i Excel til Windows

Varianten med tilbageskrivning kræver en makroaktiveret arbejdsbog og godkendelse til at køre VBA i målmiljøet.

1. Brug **Gem som → Excel-projektmappe med aktiverede makroer (.xlsm)** på arbejdskopien.
2. Brug den almindelige tabel **BFE_liste** på arket **Ejendomme**. Her er **BFE** en indtastet værdi. Det nuværende Power Query-resultat skal ligge på arket **Registerdata** i tabellen **BBR_Ejendomme**. Hvis du stadig har den oprindelige opsætning, så omdøb først resultatarkets fane **Ejendomme** til **Registerdata** og resultattabellen under **Tabeldesign** til **BBR_Ejendomme**. Omdøb derefter fanen **bfe-numre** til **Ejendomme**. Behold forespørgselsnavnene.
3. Sørg for, at **BFE_liste** har kolonner med disse fem overskrifter, i valgfri rækkefølge: **Adresse**, **Anvendelse (BBR)**, **Antal opførte bygninger**, **Antal opførte anlæg**, **Bemærkning**. Flyt eventuelle egne noter til en særskilt kolonne før første kørsel. Hvis registerfelterne allerede har XOPSLAG-formler, erstatter den første vellykkede kørsel dem med værdier.
4. Hent [OpdaterEjendomme.bas](windows/OpdaterEjendomme.bas) med GitHubs **Download raw file**. I Excel vælger du **Alt+F11**, markerer projektet for den rigtige arbejdsbog og vælger **Filer → Importér fil**. Vælg den hentede fil.
5. På **Ejendomme**, vælg **Indsæt → Figurer**, indsæt en figur med teksten **Opdatér ejendomme**, højreklik og vælg **Tildel makro → OpdaterEjendomme**. Gem projektmappen. **Registerdata** kan skjules.
6. Afprøv knappen i kopien efter sortering af hele ejendomstabellen. Kontrollér to forskellige BFE, at en egen note og vedligeholdelsesfelterne følger samme ejendom, og at et registreret nul stadig vises som 0. Tjek også en ny tabelrække. Lad klientarket være ubeskyttet under prøven.

## Klientens arbejdsgang

Tilføj en række i **Ejendomme**, skriv BFE og de manuelle oplysninger, og klik **Opdatér ejendomme**. Knappen opdaterer ejendomsopslaget for BFE-listen og skriver de fem registerfelter ind efter BFE. En ændring af sne, grønt eller egne noter kan gemmes med det samme. **Data → Opdater alle** opdaterer forespørgslerne, men det er knappen, der også skriver værdierne på klientarket.

Ved en stoppet opdatering viser Excel en besked. Hvis en gennemført registerforespørgsel melder en delvis oplysning for et BFE, skrives dens **Bemærkning** og det eventuelt tomme antal, så klienten kan se registerets aktuelle svar.
