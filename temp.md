# Opdatér den eksisterende arbejdsbog med tekniske anlæg

Åbn **Data → Forespørgsler og forbindelser** i Excel.

## 1. Opdatér BFEopslag

Dobbeltklik på **BFEopslag**, og vælg **Avanceret editor**. Erstat hele indholdet med [koden i BFEopslag.pq](windows/BFEopslag.pq). Brug kopiknappen øverst i GitHubs kodevisning. Vælg **Udført**.

## 2. Opdatér Ejendomme

Vælg **Ejendomme → Avanceret editor**. Erstat indholdet med denne linje, og vælg **Udført**.

```powerquery
Table.RemoveColumns(BFEopslag, {"Bygninger", "TekniskeAnlaeg"})
```

## 3. Opret arket Tekniske anlæg

Opret en **tom forespørgsel** med navnet **Tekniske anlæg**. Indsæt koden i **Avanceret editor**, og vælg **Luk og indlæs til… → Tabel → Nyt regneark**.

```powerquery
let
    Fund = Table.SelectRows(BFEopslag, each [TekniskeAnlaeg] <> null and not Table.IsEmpty([TekniskeAnlaeg])),
    Valg = Table.SelectColumns(Fund, {"BFE", "OpslagstidUTC", "TekniskeAnlaeg"}),
    Felter = {"Anlaegsnummer", "Anlægstype", "Klassifikation", "Anlaegsadresse", "BBRstatus", "Driftskode", "Kobling", "Adressestatus"},
    Navne = {"Anlægsnummer", "Anlægstype", "Klassifikation", "Anlægsadresse", "BBR-status", "Driftskode", "Kobling", "Adressestatus"}
in
    Table.ExpandTableColumn(Valg, "TekniskeAnlaeg", Felter, Navne)
```

## 4. Opret arket Optælling

Opret en **tom forespørgsel** med navnet **Optælling**. Indsæt koden i **Avanceret editor**, og indlæs den som tabel i et nyt regneark.

```powerquery
let
    Kilde = BFEopslag,
    Optæl = (kategori as text, kolonne as text, id as text, antal as text) as record =>
        let
            Tabeller = List.RemoveNulls(Table.Column(Kilde, kolonne)),
            Ider = List.Combine(List.Transform(Tabeller, each Table.Column(_, id)))
        in
            [Kategori = kategori, Rækker = List.Count(Ider), Unikke = List.Count(List.Distinct(Ider)),
             UafklaredeBFE = Table.RowCount(Kilde) - List.NonNullCount(Table.Column(Kilde, antal))]
in
    Table.FromRecords({Optæl("Opførte bygninger", "Bygninger", "BygningsID", "Antal"),
                       Optæl("Tekniske anlæg, alle fundne statusser", "TekniskeAnlaeg", "AnlaegsID", "AntalAnlaeg")})
```

## 5. Opdatér og kontrollér

- Vælg **Data → Opdater alle**.
- Filtrér **Bygninger** og **Tekniske anlæg** på BFE **2406207**. Kontrollér, at du ser bygning **1, 2 og 3** samt teknisk anlæg **1**, klasse **1350 – Offentligt rensningsanlæg**.
- Åbn **Optælling**. Sammenhold **Rækker** for bygninger med de **148** fra sidste kørsel. Aflæs **Unikke** for både bygninger og anlæg. Hvis **UafklaredeBFE** er større end nul, så gennemgå **Opslagsstatus**, **Anlaegsstatus** og **Bygningskontrol** i **Ejendomme**, før du bruger tallene som totaler.
