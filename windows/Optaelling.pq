let
    Kilde = Table.Buffer(Table.SelectColumns(BFEopslag, {"Bygninger", "TekniskeAnlaeg", "Antal", "OpfoerteAnlaeg"})),
    Optæl = (kategori as text, kolonne as text, id as text, antal as text) as record =>
        let
            Tabeller = List.RemoveNulls(Table.Column(Kilde, kolonne)),
            Ider = List.Buffer(List.Combine(List.Transform(Tabeller, each Table.Column(_, id))))
        in
            [Kategori = kategori, Rækker = List.Count(Ider), Unikke = List.Count(List.Distinct(Ider)),
             UafklaredeBFE = Table.RowCount(Kilde) - List.NonNullCount(Table.Column(Kilde, antal))]
in
    Table.FromRecords({Optæl("Opførte bygninger", "Bygninger", "BygningsID", "Antal"),
                       Optæl("Opførte tekniske anlæg", "TekniskeAnlaeg", "AnlaegsID", "OpfoerteAnlaeg")})
