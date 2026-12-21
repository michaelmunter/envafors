# Gør ejendomsarket hurtigere at redigere

## Find først ud af, hvornår det går langsomt

Vent, til **Data → Forespørgsler og forbindelser** viser, at opdateringen er færdig. Skriv derefter i en manuel kolonne på **Ejendomme**, og prøv at sortere tabellen.

- **Hvis det kun er Opdater alle, der tager tid**, kan du beholde de nuværende formler. Har du kun brug for nye tal på ejendomsarket, så højreklik på forespørgslen **Ejendomme** og vælg **Opdater**. Brug **Opdater alle**, når også detaljearkene og optællingen skal være ajour.
- **Hvis indtastning eller sortering også hakker**, så prøv nedenstående i en kopi. For en hurtig sammenligning kan du først indsætte de fem registerkolonner som værdier oven i sig selv i testkopien og gentage samme handling uden at opdatere. Hvis det stadig hakker lige meget, så oplys hvilken handling der udløser ventetiden, før du ændrer formlerne i originalen.

## Erstat de fem gentagne opslag

Tilføj én tabelkolonne med navnet **Registerrække** i `BFE_liste` på **Ejendomme**. Sæt denne formel i dens første datarække. Et kendt BFE skal vise et tal større end nul.

**Registerrække**

```excel
=HVIS([@BFE]="";0;HVISIT(XSAMMENLIGN([@BFE]&"";BBR_Ejendomme[BFE];0);0))
```

Erstat formlen i hver af de fem registerkolonner med den tilsvarende formel nedenfor. Kontrollér, at Excel udfylder **hele datadelen af hver tabelkolonne**. Om nødvendigt kan du markere fra den nye formel til sidste tabelrække i den pågældende kolonne og bruge **Ctrl+D**.

**Adresse**

```excel
=HVIS([@Registerrække]=0;"";HVIS(ER.TOM(INDEKS(BBR_Ejendomme[Adresse];[@Registerrække]));"";INDEKS(BBR_Ejendomme[Adresse];[@Registerrække])))
```

**Anvendelse (BBR)**

```excel
=HVIS([@Registerrække]=0;"";HVIS(ER.TOM(INDEKS(BBR_Ejendomme[[Anvendelse (BBR)]];[@Registerrække]));"";INDEKS(BBR_Ejendomme[[Anvendelse (BBR)]];[@Registerrække])))
```

**Antal opførte bygninger**

```excel
=HVIS([@Registerrække]=0;"";HVIS(ER.TOM(INDEKS(BBR_Ejendomme[Antal opførte bygninger];[@Registerrække]));"";INDEKS(BBR_Ejendomme[Antal opførte bygninger];[@Registerrække])))
```

**Antal opførte anlæg**

```excel
=HVIS([@Registerrække]=0;"";HVIS(ER.TOM(INDEKS(BBR_Ejendomme[Antal opførte anlæg];[@Registerrække]));"";INDEKS(BBR_Ejendomme[Antal opførte anlæg];[@Registerrække])))
```

**Bemærkning**

```excel
=HVIS([@Registerrække]=0;HVIS([@BFE]="";"";"Afventer registeropslag");HVIS(ER.TOM(INDEKS(BBR_Ejendomme[Bemærkning];[@Registerrække]));"";INDEKS(BBR_Ejendomme[Bemærkning];[@Registerrække])))
```

Sortér tabellen igen uden at opdatere registeret, og sammenlign med før. Tjek et BFE med **0 opførte anlæg** og ét med en tom registerbemærkning. Du kan skjule kolonnen **Registerrække** efter kontrollen. Nye ejendomme tilføjes stadig ved at skrive BFE i en ny tabelrække og opdatere registerdata.
