# Hent GPS, når ejendommen kun har postnummer og by

1. Åbn **BFEopslag** i Power Query. Vælg **Avanceret editor**, erstat koden med [BFEopslag.pq](windows/BFEopslag.pq), og vælg **Udført → Luk og indlæs**. Opdatér forespørgslen **Ejendomme**, som indlæses på **Registerdata**. Din eksisterende **GPS**-kolonne modtager resultatet.
2. Hvis du bruger tabelkolonnen **Google Maps** på **Ejendomme**, så erstat dens formel med denne. Ét punkt åbner i Google Maps. Ved flere punkter åbner linket ejendommen på Matriklen.dk, hvor du kan se alle jordstykker samlet.

```excel
=HVIS([@Registerrække]=0;"";LET(gps;INDEKS(BBR_Ejendomme[GPS];[@Registerrække]);antal;1+LÆNGDE(gps)-LÆNGDE(UDSKIFT(gps;TEGN(10);""));HVIS(ELLER(gps="";gps=0);"";HYPERLINK(HVIS(antal=1;"https://www.google.com/maps/search/?api=1&query="&UDSKIFT(gps;",";"%2C");"https://www.matriklen.dk/kort/ejendom/"&[@BFE]);HVIS(antal=1;gps;"Vis "&antal&" jordstykker")))))
```

**Kontrollér BFE 10104172.** På **Ejendomme** skal linket hedde **Vis 3 jordstykker**. På **Registerdata** har GPS-cellen én linje pr. matrikel. Vælg **Ombryd tekst**, hvis kun den første linje er synlig. Vil du se ét af punkterne i Google Maps, så markér koordinatparret efter `|` i formellinjen, kopiér det, og tryk **Esc**. BFE **2531351** skal vise ét koordinatpar. [Ejendommen med tre jordstykker](https://www.matriklen.dk/kort/sfe/10104172)
