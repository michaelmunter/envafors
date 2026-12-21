let
    Fund = Table.SelectRows(BFEopslag, each [TekniskeAnlaeg] <> null and not Table.IsEmpty([TekniskeAnlaeg])),
    Valg = Table.SelectColumns(Fund, {"BFE", "CVR", "OpslagstidUTC", "TekniskeAnlaeg"}),
    Felter = {"Anlaegsnummer", "Anlægstype", "Klassifikation", "Anlaegsadresse", "BBRstatustekst", "Driftstekst", "Kobling", "Adressestatus", "AnlaegsID"},
    Navne = {"Anlægsnummer", "Anlægstype", "Klassifikation", "Anlægsadresse", "BBR-status", "Driftsstatus", "Kobling", "Adressestatus", "Anlægs-ID"}
in
    Table.ExpandTableColumn(Valg, "TekniskeAnlaeg", Felter, Navne)
