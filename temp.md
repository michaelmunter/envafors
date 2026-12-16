# Ret den langsomme opdatering af Ejendomme

1. Hvis Excel stadig henter data, så annullér opdateringen. Åbn **Data → Forespørgsler og forbindelser**, og dobbeltklik på **Ejendomme**.
2. Vælg **Avanceret editor**, erstat indholdet med koden herunder, og vælg **Udført**.

```powerquery
Table.SelectColumns(BFEopslag, {
    "BFE", "Antal", "Opslagsstatus", "AntalAnlaeg", "OpfoerteAnlaeg",
    "Anlaegsstatus", "Bygningskontrol", "OpslagstidUTC"
})
```

3. Mens editoren er åben, vælg **BFEopslag → Avanceret editor**. Erstat hele indholdet fra trin 1 i den tidligere vejledning med [den rettede kode](windows/BFEopslag.pq). Brug kopiknappen på GitHub. Vælg **Udført** og derefter **Luk og indlæs**.
4. Kontrollér **Ejendomme**, når indlæsningen er færdig. Hvis arket mangler at blive opdateret, så højreklik på **Ejendomme** i **Forespørgsler og forbindelser**, og vælg **Opdater**. For BFE **2406207** forventer vi **Antal = 3**, **AntalAnlaeg = 1** og **OpfoerteAnlaeg = 1**.

Når tallene stemmer, kan du fortsætte med [de to nye ark](windows/README.md#tekniske-anlæg).
