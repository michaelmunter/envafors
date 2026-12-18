# Brug Ejendomme som klientens faste arbejdsark

## Flyt visningen én gang

1. Gem en kopi af arbejdsbogen. Omdøb **arkfanen** på det nuværende forespørgselsark **Ejendomme** til **Registerdata**. Klik i resultattabellen på det ark, og sæt **Tabeldesign → Tabelnavn** til `BBR_Ejendomme`. Lad forespørgslen beholde navnet **Ejendomme** og sin indlæsning på dette ark.
2. Omdøb **arkfanen** **bfe-numre** til **Ejendomme**. Den eksisterende almindelige tabel på arket skal fortsat hedde `BFE_liste`, og kolonne A skal fortsat hedde **BFE**. Dens numre er nu både klientens ejendomsliste og input til registeropslagene.
3. Tilføj de fem registerkolonner nedenfor **inde i** `BFE_liste`. Skriv overskriften, og indsæt formlen i første datarække. Excel udfylder kolonnen. Formlerne passer til dansk Excel med XOPSLAG.
4. Tilføj dine egne kolonner i samme tabel, fx **Sagsnummer** og **Egen note**. Har du allerede skrevet oplysninger ved siden af det gamle udtræk, så hent dem over **efter BFE**, kontrollér dem, og indsæt dem som værdier. Brug en separat kolonne til egne noter, så **Bemærkning** kan vise registerets besked.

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

## Vis sne og grønne arealer på samme række

Har du allerede lavet de to formler til vedligeholdelse, så sæt dem ind som tabelkolonner på det nye **Ejendomme**. De bruger rækkens `[@BFE]` og samler alle godkendte områder og ydelser for ejendommen. [Kopiér formlerne til sne og grønne arealer](windows/README.md#formler-til-vedligeholdelse)

Hvis klienten vil vedligeholde sne og grønne arealer i hånden fremover, kan de to kolonner også være almindelige tekstfelter. Overfør i så fald de allerede afstemte beskrivelser pr. BFE som værdier. Senere ændringer i XLS-listerne kræver da en rettelse på ejendommen.

## Sådan tilføjer klienten en ejendom

1. Tilføj en **ny tabelrække** i **Ejendomme**. Skriv BFE og de manuelle oplysninger på samme række. Brug ét BFE pr. ejendom og sortér hele tabellen.
2. Vælg **Data → Opdater alle**. Mens et nyt BFE afventer første opslag, viser **Bemærkning** teksten *Afventer registeropslag*. Når opdateringen er færdig, kommer registeroplysningerne frem på rækken. Vedligeholdelsesfelterne viser de godkendte match fra samkørselsarket.
3. Kontrollér opsætningen én gang før overdragelse. Indtast en note ved et kendt BFE, sortér tabellen og kør **Opdater alle**. Kontrollér, at noten følger samme BFE, og at en ny tabelrække arver formlerne. Derefter kan **Registerdata** og de øvrige hjælpeark skjules.
