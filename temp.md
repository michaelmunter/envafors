# Hent hele GPS-listen ind på Ejendomme

1. Højreklik i tabellen på **Registerdata** og vælg **Opdater**. Så kommer koordinaterne, du slettede, tilbage fra kilden.
2. Erstat formlen i GPS-kolonnen på **Ejendomme** med formlen nedenfor. Lad Excel udfylde GPS-kolonnen. Formlen slår kun BFE-nummeret op og læser GPS-cellen på den fundne række.

```excel
=LET(pos;HVISIT(XSAMMENLIGN(FJERN.OVERFLØDIGE.BLANKE(BFE_liste[@BFE]&"");BBR_Ejendomme[BFE];0);0);HVIS(pos=0;"";HVIS(ER.TOM(INDEKS(BBR_Ejendomme[GPS];pos));"";INDEKS(BBR_Ejendomme[GPS];pos))))
```

3. Kontrollér BFE **100008050**. Skriv `=EKSAKT(` i en ledig celle, klik på GPS-cellen for BFE-nummeret på **Ejendomme**, skriv `;`, klik på GPS-cellen for samme BFE på **Registerdata**, og afslut med `)` og **Enter**. Når den fulde liste er tilbage på **Registerdata**, betyder **SAND**, at alle tegn og linjeskift er kommet med. Hvis Excel viser en fejl, så notér fejlkoden fra GPS-cellen på **Ejendomme**.
