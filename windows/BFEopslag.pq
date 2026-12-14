let
    // false henter hele tabellen. true er en prøve med det første nummer.
    KunFoerste = true,
    Kilde = Excel.CurrentWorkbook(){[Name = "BFE_liste"]}[Content],
    BfeTekst = (v as any) as nullable text =>
        if v = null then null
        else if v is number then Number.ToText(v, "0.################", "en-US")
        else Text.Trim(Text.From(v, "da-DK")),
    Numre = List.Distinct(List.RemoveItems(List.Transform(Kilde[BFE], BfeTekst), {null, ""})),
    Valgte = if KunFoerste then List.FirstN(Numre, 1) else Numre,
    Tid = DateTimeZone.ToText(DateTimeZone.FixedUtcNow(), [Format = "yyyy-MM-dd'T'HH:mm:ss'Z'", Culture = "en-US"]),
    Literal = (v as any) as text => Text.FromBinary(Json.FromValue(v), TextEncoding.Utf8),

    // Ét fast tidspunkt for alle led i denne evaluering, også ved sideinddeling.
    Hent = (register as text, entitet as text, filter as text, felter as text) as list =>
        let
            Side = (cursor as nullable text) as record =>
                let
                    Efter = if cursor = null then "" else ", after: " & Literal(cursor),
                    Query = "{ " & entitet & "(first: 100" & Efter &
                        ", registreringstid: " & Literal(Tid) & ", virkningstid: " & Literal(Tid) &
                        ", where: {" & filter & "}) { pageInfo { hasNextPage endCursor } nodes { " & felter & " } } }",
                    Indstillinger = [ApiKeyName = "apiKey", Query = [query = Query], ManualStatusHandling = {400}],
                    WebSvar = try (if register = "BBR"
                        then Web.Contents("https://graphql.datafordeler.dk/BBR/v3", Indstillinger)
                        else Web.Contents("https://graphql.datafordeler.dk/DAR/v3", Indstillinger)),
                    Svar = if WebSvar[HasError] then
                               error (register & ": " & Text.BeforeDelimiter(WebSvar[Error][Message] & "https://", "https://"))
                           else Json.Document(WebSvar[Value]),
                    Fejl = Record.FieldOrDefault(Svar, "errors", {}),
                    Data = if List.IsEmpty(Fejl) then Record.Field(Svar[data], entitet)
                           else error (entitet & ": " & Text.Combine(List.Transform(Fejl, each [message]), " | "))
                in
                    Data,
            Sider = List.Generate(
                () => [Data = Side(null), Cursor = null],
                each [Data] <> null,
                each if not [Data][pageInfo][hasNextPage] then [Data = null, Cursor = null]
                     else let c = [Data][pageInfo][endCursor] in
                          if c = null or c = [Cursor] then error "Datafordeleren mangler næste sidemarkør."
                          else [Data = Side(c), Cursor = c],
                each [Data][nodes]
            )
        in
            List.Combine(Sider),

    // Højst 20 ID'er pr. GET, så URL'en også kan bruges fra Excel.
    Via = (entitet as text, felt as text, ider as list, felter as text) as list =>
        let
            Gyldige = List.Transform(ider, each if _ = null or _ = "" then error ("Manglende reference i " & entitet) else _),
            Grupper = List.Split(List.Distinct(Gyldige), 20),
            HentGruppe = (gruppe as list) as list =>
                let
                    Poster = Hent("BBR", entitet, felt & ": { in: " & Literal(gruppe) & " }", felter),
                    Tjek = List.AllTrue(List.Transform(Poster, each List.Contains(gruppe, Record.Field(_, felt)))),
                    Mangler = felt = "id_lokalId" and
                        not List.IsEmpty(List.Difference(gruppe, List.Transform(Poster, each [id_lokalId])))
                in
                    if not Tjek or Mangler then error ("Uoverensstemmelse i ID ved " & entitet) else Poster
        in
            List.Combine(List.Transform(Grupper, HentGruppe)),
    IdListe = (poster as list, felt as text) as list => List.Transform(poster, each Record.Field(_, felt)),
    BygFelter = "id_lokalId status grund ejerlejlighed husnummer byg007Bygningsnummer byg021BygningensAnvendelse",
    BygningerVia = (felt as text, ider as list, vej as text) as list =>
        let
            Fund = Via("BBR_Bygning", felt, ider, BygFelter),
            Opfoerte = List.Select(Fund, each [status] = "6")
        in
            List.Transform(Opfoerte, each Record.AddField(_, "Kobling", vej)),
    // Hjælpetabellerne kan mangle livscyklusstatus. Deres tidsfiltre gælder altid.
    Relationer = (entitet as text, felt as text, ider as list, andetFelt as text) as record =>
        let
            Poster = Via(entitet, felt, ider, felt & " " & andetFelt & " status"),
            Aktuelle = List.Select(Poster, each
                if List.Contains({null, "7"}, [status]) then true
                else if List.Contains({"9", "10", "11", "14"}, [status]) then false
                else error ("Kontrollér relationsstatus " & [status] & " i " & entitet))
        in
            [Ider = IdListe(Aktuelle, andetFelt), Note = if List.Contains(IdListe(Aktuelle, "status"), null)
                then " (mindst én relation for BFE mangler status)" else ""],

    FindBygninger = (bfe as text) as list =>
        let
            Ejendomme = Hent("BBR", "BBR_Ejendomsrelation", "bfeNummer: { eq: " & bfe & " }, status: { eq: ""7"" }",
                "bfeNummer id_lokalId ejendomstype"),
            Typer = List.Distinct(IdListe(Ejendomme, "ejendomstype")),
            Ejertype =
                if List.IsEmpty(Ejendomme) then error "Ingen gældende ejendomsrelation i BBR"
                else if not List.AllTrue(List.Transform(Ejendomme, each BfeTekst([bfeNummer]) = bfe))
                    then error "BBR returnerede et andet BFE-nummer"
                else if List.Count(Typer) <> 1 then error "Flere ejendomstyper for samme BFE"
                else Typer{0},
            Ider = IdListe(Ejendomme, "id_lokalId"),
            Grunde = Via("BBR_Grund", "bestemtFastEjendom", Ider, "id_lokalId bestemtFastEjendom status"),
            GrundIder = IdListe(List.Select(Grunde, each [status] = "7"), "id_lokalId"),
            Bpfg = Relationer("BBR_BygningEjendomsrelation", "bygningPaaFremmedGrund", Ider, "bygning"),
            Enhedsrelation = Relationer("BBR_EnhedEjendomsrelation", "ejerlejlighed", Ider, "enhed"),
            Enheder = Via("BBR_Enhed", "id_lokalId", Enhedsrelation[Ider], "id_lokalId status bygning"),
            EnhedsBygninger = IdListe(List.Select(Enheder, each List.Contains({"6", "7"}, [status])), "bygning"),
            Bygninger =
                if Ejertype = "1" then
                    if List.IsEmpty(GrundIder) then error "Ingen gældende BBR-grund knyttet til BFE"
                    else BygningerVia("grund", GrundIder, "På ejendommens grund")
                else if Ejertype = "2" then BygningerVia("id_lokalId", Bpfg[Ider], "Bygning på fremmed grund" & Bpfg[Note])
                else if Ejertype = "3" then List.Combine({
                    BygningerVia("ejerlejlighed", Ider, "Bygning tilknyttet ejerlejlighed"),
                    BygningerVia("id_lokalId", EnhedsBygninger, "Bygning med enhed i ejerlejlighed" & Enhedsrelation[Note])})
                else error "Ukendt ejendomstype i BBR"
        in
            Bygninger,

    FindAdresse = (id as nullable text) as record =>
        let
            Fund = Hent("DAR", "DAR_Husnummer", "id_lokalId: { eq: " & Literal(id) & " }",
                "id_lokalId adgangsadressebetegnelse status"),
            Match = if List.Count(Fund) = 1 then Fund{0} else null
        in
            if id = null or id = "" then [Bygningsadresse = null, Adressestatus = "Husnummer-ID mangler"]
            else if List.IsEmpty(Fund) then [Bygningsadresse = null, Adressestatus = "Ingen DAR-post"]
            else if Match = null or Match[id_lokalId] <> id then error "Uventet ID eller flere DAR-poster"
            else if Match[status] <> "3" then [Bygningsadresse = null, Adressestatus = "Kontrollér DAR-status " & Text.From(Match[status] ?? "ukendt")]
            else [Bygningsadresse = Match[adgangsadressebetegnelse],
                  Adressestatus = if Match[adgangsadressebetegnelse] = null then "Adressetekst mangler" else "OK"],

    Detaljer = (bfe as text) as table =>
        let
            Fund = Table.FromRecords(FindBygninger(bfe),
                {"id_lokalId", "byg007Bygningsnummer", "byg021BygningensAnvendelse", "husnummer", "Kobling"}),
            // Saml kun helt ens bygningsdata. Modstridende værdier kræver kontrol.
            Samlet = Table.Group(Fund, {"id_lokalId"}, {{"Bygning", (t) =>
                let Varianter = Table.Distinct(Table.RemoveColumns(t, {"Kobling"}))
                in if Table.RowCount(Varianter) <> 1 then error "Modstridende værdier for samme bygnings-ID"
                   else Varianter{0}}, {"Kobling", each Text.Combine(List.Sort(List.Distinct([Kobling])), " / ")}}),
            Felter = {"byg007Bygningsnummer", "byg021BygningensAnvendelse", "husnummer"},
            Byg = Table.ExpandRecordColumn(Samlet, "Bygning", Felter, {"Bygningsnummer", "Anvendelseskode", "HusnummerID"}),
            MedAdresse = Table.AddColumn(Byg, "DAR", each
                let h = [HusnummerID], a = try (
                    let r = FindAdresse(h) in
                        if Value.Is(r[Adressestatus], type text) and Value.Is(r[Bygningsadresse], type nullable text)
                        then r else error "DAR returnerede uventede feltværdier")
                in if a[HasError] then [Bygningsadresse = null, Adressestatus = "DAR-opslag fejlede: " & a[Error][Message]] else a[Value]),
            Ud = Table.ExpandRecordColumn(MedAdresse, "DAR", {"Bygningsadresse", "Adressestatus"})
        in
            Table.RenameColumns(Ud, {{"id_lokalId", "BygningsID"}}),

    Opslag = (bfe as text) as record =>
        let
            Gyldigt = Text.Length(bfe) <= 15 and Text.Select(bfe, {"0".."9"}) = bfe and not Text.StartsWith(bfe, "0"),
            Svar = try (
                let t = Table.Buffer(Detaljer(bfe))
                in if Table.IsEmpty(Table.SelectRowsWithErrors(t)) then t
                   else error "Kontrollér BBR-data: modstridende værdier eller en fejl i en bygningsrække"),
            Antal = Table.RowCount(Svar[Value])
        in
            if not Gyldigt then [Antal = null, Opslagsstatus = "Ugyldigt BFE-nummer", Bygninger = null]
            else if Svar[HasError] then [Antal = null, Opslagsstatus = Svar[Error][Message], Bygninger = null]
            else [Antal = Antal, Opslagsstatus = if Antal = 0 then "Ingen opførte bygninger fundet" else "OK", Bygninger = Svar[Value]],

    Input = Table.FromColumns({Valgte}, type table [BFE = text]),
    MedOpslag = Table.AddColumn(Input, "Resultat", each Opslag([BFE])),
    Output = Table.ExpandRecordColumn(MedOpslag, "Resultat", {"Antal", "Opslagsstatus", "Bygninger"})
in
    Table.AddColumn(Output, "OpslagstidUTC", each Tid, type text)
