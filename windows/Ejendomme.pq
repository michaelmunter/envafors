let
    Valg = Table.SelectColumns(BFEopslag, {"BFE", "CVR", "Adresse", "GPS", "Anvendelse", "Antal", "OpfoerteAnlaeg", "Bemærkning"}),
    Navne = Table.RenameColumns(Valg, {{"Anvendelse", "Anvendelse (BBR)"}, {"Antal", "Antal opførte bygninger"}, {"OpfoerteAnlaeg", "Antal opførte anlæg"}})
in
    Table.TransformColumnTypes(Navne, {{"BFE", type text}, {"Adresse", type text}, {"GPS", type text}, {"Anvendelse (BBR)", type text},
        {"Antal opførte bygninger", Int64.Type}, {"Antal opførte anlæg", Int64.Type}, {"Bemærkning", type text}})
