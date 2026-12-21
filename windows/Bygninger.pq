let
    Fund = Table.SelectRows(BFEopslag, each [Bygninger] <> null and not Table.IsEmpty([Bygninger])),
    Valg = Table.SelectColumns(Fund, {"BFE", "CVR", "OpslagstidUTC", "Bygninger"}),
    Felter = {"Bygningsnummer", "Bygningsadresse", "Anvendelseskode", "BBRstatustekst", "Kobling", "Adressestatus", "BygningsID"},
    Navne = {"Bygningsnummer", "Bygningsadresse", "Anvendelseskode", "BBR-status", "Kobling", "Adressestatus", "Bygnings-ID"}
in
    Table.ExpandTableColumn(Valg, "Bygninger", Felter, Navne)
