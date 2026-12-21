# GPS på ejendomme med matrikelbetegnelse

1. Åbn **BFEopslag** i Power Query. Vælg **Avanceret editor**, indsæt den nye [BFEopslag.pq](windows/BFEopslag.pq), og tryk **Udført**.
2. Åbn **Ejendomme**, forespørgslen der indlæses på **Registerdata**. I linjen `Valg = Table.SelectColumns(...)` tilføjer du `"GPS",` lige efter `"Adresse",`. Hvis du bruger standardkolonnerne, kan du kopiere hele [Ejendomme.pq](windows/Ejendomme.pq).
3. Vælg **Luk og indlæs**, og opdatér forespørgslen **Ejendomme**. Hvis Excel spørger om adgang til `https://kort.vd.dk`, vælg **Anonym**. På **Registerdata** kan du nu kopiere **GPS** direkte til Google Maps.
4. For at få et klikbart link på **Ejendomme** tilføjer du en tabelkolonne med navnet **Google Maps**. Indsæt denne formel i dens første datarække.

```excel
=HVIS([@Registerrække]=0;"";LET(punkt;INDEKS(BBR_Ejendomme[GPS];[@Registerrække]);HVIS(ELLER(punkt="";punkt=0);"";HYPERLINK("https://www.google.com/maps/search/?api=1&query="&UDSKIFT(punkt;",";"%2C");punkt))))
```

**Prøv med BFE `100848733`.** Rækken for matrikel 8hc i Holmstrup skal vise `55.4065487,11.3297346`. Klik på koordinaterne for at se grunden. GPS er tom ved almindelige adresser. Hvis en matrikelbetegnelse ikke giver et entydigt punkt, står årsagen i **Bemærkning**. [Vis kontrolpunktet i Google Maps](https://www.google.com/maps/search/?api=1&query=55.4065487%2C11.3297346)
