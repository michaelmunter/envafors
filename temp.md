# Indsæt XOPSLAG på Ejendomme

Efter omdøbningen er **Ejendomme** dit arbejdsark med tabellen `BFE_liste`. På **Registerdata** ligger tabellen `BBR_Ejendomme`, som forespørgslen udfylder. Brug ét BFE-nummer pr. række, uden mellemrum.

1. Hvis du allerede har indsat knappen **Opdatér ejendomme**, så fjern figuren fra arket. Den gamle makro vil overskrive formlerne, hvis den køres.
2. Tilføj de fem overskrifter nedenfor som kolonner i `BFE_liste`, hvis de mangler. I hver kolonne indsætter du den tilhørende formel i den første datacelle. Kontrollér, at Excel udfylder hele tabelkolonnen. Hvis den allerede indeholder faste værdier, kan du markere datacellerne i netop den kolonne fra den første formel til sidste tabelrække og bruge **Ctrl+D** til at udfylde nedad.
3. Behold egne oplysninger i selvstændige tabelkolonner, fx **Egen note**. Registerets **Bemærkning** kommer fra opslaget.

**Adresse**

```excel
=HVIS([@BFE]="";"";XOPSLAG([@BFE]&"";BBR_Ejendomme[BFE];HVIS(ER.TOM(BBR_Ejendomme[Adresse]);"";BBR_Ejendomme[Adresse]);"";0))
```

**Anvendelse (BBR)**

```excel
=HVIS([@BFE]="";"";XOPSLAG([@BFE]&"";BBR_Ejendomme[BFE];HVIS(ER.TOM(BBR_Ejendomme[[Anvendelse (BBR)]]);"";BBR_Ejendomme[[Anvendelse (BBR)]]);"";0))
```

**Antal opførte bygninger**

```excel
=HVIS([@BFE]="";"";XOPSLAG([@BFE]&"";BBR_Ejendomme[BFE];HVIS(ER.TOM(BBR_Ejendomme[Antal opførte bygninger]);"";BBR_Ejendomme[Antal opførte bygninger]);"";0))
```

**Antal opførte anlæg**

```excel
=HVIS([@BFE]="";"";XOPSLAG([@BFE]&"";BBR_Ejendomme[BFE];HVIS(ER.TOM(BBR_Ejendomme[Antal opførte anlæg]);"";BBR_Ejendomme[Antal opførte anlæg]);"";0))
```

**Bemærkning**

```excel
=HVIS([@BFE]="";"";XOPSLAG([@BFE]&"";BBR_Ejendomme[BFE];HVIS(ER.TOM(BBR_Ejendomme[Bemærkning]);"";BBR_Ejendomme[Bemærkning]);"Afventer registeropslag";0))
```

## Når du tilføjer en ejendom

Tilføj en **ny tabelrække** på **Ejendomme**, skriv BFE og dine manuelle oplysninger, og vælg **Data → Opdater alle**. Indtil nummeret findes i registertabellen, viser **Bemærkning** *Afventer registeropslag*. Når forespørgslen er færdig, genberegner Excel formlerne ved automatisk beregning.

Kontrollér første gang, at den nye række arver alle fem formler. Du kan sortere hele tabellen eller flytte kolonnerne. Opslaget følger rækkens BFE, og et tomt registerfelt vises tomt, mens et registreret nul vises som **0**.
