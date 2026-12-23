# Når GPS er udfyldt i Registerdata og ser tom ud i Ejendomme

1. Vælg en tom celle uden for tabellen på **Ejendomme**, skriv `=LÆNGDE(`, klik på GPS-cellen for den berørte ejendom, skriv `)` og tryk **Enter**.
2. **Over 0 tegn:** GPS-cellen indeholder en værdi. Slå **Hjem → Ombryd tekst** og **Juster øverst** til på GPS-cellen, og dobbeltklik på rækkens nederste kant mellem rækkenumrene til venstre. [Microsoft om ombrudt tekst](https://support.microsoft.com/da-dk/excel/wrap-text-in-a-cell-in-excel)
3. **0 tegn:** Klik på selve GPS-cellen på **Ejendomme**, og se i formellinjen. Hvis den er tom eller har en anden formel end de GPS-rækker, der virker, så indsæt den sædvanlige formel i den berørte GPS-celle.

```excel
=T(XOPSLAG(FJERN.OVERFLØDIGE.BLANKE(BFE_liste[@BFE]&"");BBR_Ejendomme[BFE];BBR_Ejendomme[GPS];""))
```

**Hvis formlen allerede står der, og længden er 0:** Sæt denne kontrol i en ledig celle uden for tabellen. Den slår BFE 100008050 op direkte og tæller tegnene i den GPS-tekst, opslaget finder.

```excel
=LÆNGDE(T(XOPSLAG("100008050";BBR_Ejendomme[BFE];BBR_Ejendomme[GPS])))
```

Et positivt tal viser, at opslaget kan hente koordinaterne. Tryk **F9** for at genberegne, og kontrollér BFE-værdien på den berørte række, hvis den fortsat giver 0. En fejl om manglende match betyder, at Excel ikke fandt `100008050` som tekst i registertabellens BFE-kolonne. Et nul betyder, at det fundne GPS-felt ikke gav nogen tekst. [Microsoft om XOPSLAG](https://support.microsoft.com/da-dk/excel/functions/xlookup-function)
