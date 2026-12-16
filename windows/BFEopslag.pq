let
    // false henter hele tabellen. true er en prøve med det første nummer.
    KunFoerste = false,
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
                    Poster = List.Buffer(Hent("BBR", entitet, felt & ": { in: " & Literal(gruppe) & " }", felter)),
                    Tjek = List.AllTrue(List.Transform(Poster, each List.Contains(gruppe, Record.Field(_, felt)))),
                    Mangler = felt = "id_lokalId" and
                        not List.IsEmpty(List.Difference(gruppe, List.Transform(Poster, each [id_lokalId])))
                in
                    if not Tjek or Mangler then error ("Uoverensstemmelse i ID ved " & entitet) else Poster
        in
            List.Buffer(List.Combine(List.Transform(Grupper, HentGruppe))),
    IdListe = (poster as list, felt as text) as list => List.Transform(poster, each Record.Field(_, felt)),
    BygFelter = "id_lokalId status grund jordstykke ejerlejlighed husnummer byg007Bygningsnummer byg021BygningensAnvendelse",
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
            Aktuelle = List.Buffer(List.Select(Poster, each
                if List.Contains({null, "7"}, [status]) then true
                else if List.Contains({"9", "10", "11", "14"}, [status]) then false
                else error ("Kontrollér relationsstatus " & [status] & " i " & entitet)))
        in
            [Ider = IdListe(Aktuelle, andetFelt), Kilder = IdListe(Aktuelle, felt), Note = if List.Contains(IdListe(Aktuelle, "status"), null)
                then " (mindst én relation for BFE mangler status)" else ""],

    Ejendomsdata = (bfe as text) as record =>
        let
            Ejendomme = List.Buffer(Hent("BBR", "BBR_Ejendomsrelation", "bfeNummer: { eq: " & bfe & " }, status: { eq: ""7"" }",
                "bfeNummer id_lokalId ejendomstype")),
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
            EgneBygninger = BygningerVia("ejerlejlighed", Ider, "Bygning tilknyttet ejerlejlighed"),
            Jord = Relationer("BBR_GrundJordstykke", "grund", GrundIder, "jordstykke"),
            JordBygninger = BygningerVia("jordstykke", Jord[Ider], "Via jordstykke"),
            Bygninger =
                if Ejertype = "1" then
                    if List.IsEmpty(GrundIder) then error "Ingen gældende BBR-grund knyttet til BFE"
                    else BygningerVia("grund", GrundIder, "På ejendommens grund")
                else if Ejertype = "2" then BygningerVia("id_lokalId", Bpfg[Ider], "Bygning på fremmed grund" & Bpfg[Note])
                else if Ejertype = "3" then List.Combine({
                    EgneBygninger,
                    BygningerVia("id_lokalId", EnhedsBygninger, "Bygning med enhed i ejerlejlighed" & Enhedsrelation[Note])})
                else error "Ukendt ejendomstype i BBR"
        in
            [Type = Ejertype, Ider = Ider, Grunde = GrundIder, Bygninger = Bygninger,
             Jordstykker = Jord, JordBygninger = JordBygninger,
             ManglendeJord = List.Count(List.Difference(List.Distinct(GrundIder), Jord[Kilder])),
             EgneBygninger = EgneBygninger, Enheder = List.Select(Enheder, each List.Contains({"6", "7"}, [status]))],

    FindAdresse = (id as nullable text) as record =>
        let
            Fund = List.Buffer(Hent("DAR", "DAR_Husnummer", "id_lokalId: { eq: " & Literal(id) & " }",
                "id_lokalId adgangsadressebetegnelse status")),
            Match = if List.Count(Fund) = 1 then Fund{0} else null
        in
            if id = null or id = "" then [Bygningsadresse = null, Adressestatus = "Husnummer-ID mangler"]
            else if List.IsEmpty(Fund) then [Bygningsadresse = null, Adressestatus = "Ingen DAR-post"]
            else if Match = null or Match[id_lokalId] <> id then error "Uventet ID eller flere DAR-poster"
            else if Match[status] <> "3" then [Bygningsadresse = null, Adressestatus = "Kontrollér DAR-status " & Text.From(Match[status] ?? "ukendt")]
            else [Bygningsadresse = Match[adgangsadressebetegnelse],
                  Adressestatus = if Match[adgangsadressebetegnelse] = null then "Adressetekst mangler" else "OK"],

    MedAdresse = (t as table, navn as text) as table =>
        let
            MedDAR = Table.AddColumn(t, "DAR", each
                let h = [HusnummerID], a = try (
                    let r = FindAdresse(h) in
                        if Value.Is(r[Adressestatus], type text) and Value.Is(r[Bygningsadresse], type nullable text)
                        then r else error "DAR returnerede uventede feltværdier")
                in if a[HasError] then [Bygningsadresse = null, Adressestatus = "DAR-opslag fejlede: " & a[Error][Message]] else a[Value]),
            Adresse = Table.AddColumn(MedDAR, navn, each [DAR][Bygningsadresse], type nullable text),
            MedStatus = Table.AddColumn(Adresse, "Adressestatus", each [DAR][Adressestatus], type text)
        in
            Table.RemoveColumns(MedStatus, {"DAR"}),

    SamlObjekter = (poster as list, felter as list, navne as list, idNavn as text) as table =>
        let
            Tabel = Table.FromRecords(poster, {"id_lokalId", "Kobling"} & felter),
            Grupper = Table.Group(Tabel, {"id_lokalId"}, {
                {"Post", (t) =>
                    let varianter = Table.Distinct(Table.SelectColumns(t, felter))
                    in if Table.RowCount(varianter) = 1 then varianter{0}
                       else error ("Modstridende værdier for " & idNavn)},
                {"Kobling", each Text.Combine(List.Sort(List.Distinct([Kobling])), " / ")}}),
            Ud = Table.ExpandRecordColumn(Grupper, "Post", felter, navne)
        in
            Table.RenameColumns(Ud, {{"id_lokalId", idNavn}}),

    Bygningsdetaljer = (e as record) as table =>
        SamlObjekter(e[Bygninger], {"byg007Bygningsnummer", "byg021BygningensAnvendelse", "husnummer"},
            {"Bygningsnummer", "Anvendelseskode", "HusnummerID"}, "BygningsID"),

    // BBR Klassifikation, kontrolleret 16. december 2026. Bevar også nye koder.
    Anlaegstyper = [
            #"1110" = "Tank", #"1120" = "Silo", #"1130" = "Gasbeholder",
            #"1140" = "Affaldsbeholder", #"1150" = "Udskiller", #"1210" = "Vindmølle",
            #"1220" = "Slanger til jordvarme", #"1230" = "Solcelleanlæg", #"1235" = "Solvarmeanlæg",
            #"1240" = "Nødstrømsforsyningsanlæg", #"1250" = "Transformerstation", #"1255" = "Oliefyr",
            #"1260" = "Elskab", #"1265" = "Naturgasfyr", #"1270" = "(UDFASES) Andet energiproducerende eller - distribuerende anlæg",
            #"1275" = "Halmfyr", #"1280" = "Biogasanlæg", #"1285" = "Pillefyr",
            #"1290" = "Brændeovn", #"1295" = "Andet energianlæg", #"1310" = "Vandtårn",
            #"1320" = "Pumpestation", #"1330" = "Swimmingpool", #"1340" = "Privat rensningsanlæg",
            #"1350" = "Offentligt rensningsanlæg", #"1360" = "Regnvandsanlæg", #"1420" = "Sikringsrum",
            #"1430" = "Supplerende rum til beskyttelse", #"1905" = "Legeplads", #"1910" = "Teknikhus",
            #"1915" = "Døgnautomat", #"1920" = "Køleanlæg", #"1925" = "Kunstværk",
            #"1930" = "Sirene og mast med sirene", #"1935" = "Skilt", #"1940" = "Antenne og mast med antenne",
            #"1945" = "Dambrug", #"1950" = "Møddingsanlæg", #"1955" = "Andet teknisk anlæg",
            #"1960" = "(UDFASES) Ensilageanlæg", #"1965" = "Planlager", #"1970" = "Fortidsminde, historisk ruin"],
    Anlaegsdetaljer = (e as record) as table =>
        let
            Felter = {"tek007Anlaegsnummer", "tek020Klassifikation", "status", "tek110Driftstatus", "husnummer"},
            AnlaegVia = (felt as text, ider as list, vej as text) as list =>
                let poster = Via("BBR_TekniskAnlaeg", felt, ider, Text.Combine({"id_lokalId", felt} & Felter, " "))
                in List.Transform(poster, each Record.AddField(_, "Kobling", vej)),
            Type = e[Type],
            Direkte = if Type = "1" then
                          let grunde = e[Grunde],
                              jord = e[Jordstykker]
                          in if List.IsEmpty(grunde) then error "Ingen gældende BBR-grund knyttet til BFE"
                             else List.Combine({AnlaegVia("grund", grunde, "På ejendommens grund"),
                                  AnlaegVia("jordstykke", jord[Ider], "På grundens jordstykke" & jord[Note])})
                      else if Type = "2" then AnlaegVia("bygningPaaFremmedGrund", e[Ider], "Direkte på BPFG")
                      else if Type = "3" then AnlaegVia("ejerlejlighed", e[Ider], "Direkte på ejerlejlighed")
                      else error "Ukendt ejendomstype i BBR",
            // En ejerlejligheds enhed giver ikke adgang til alle anlæg i den fælles bygning.
            Bygninger = if Type = "3" then e[EgneBygninger]
                        else if Type = "1" then List.Combine({e[Bygninger], e[JordBygninger]})
                        else e[Bygninger],
            BygIder = IdListe(Bygninger, "id_lokalId"),
            BygEnheder = Via("BBR_Enhed", "bygning", BygIder, "bygning id_lokalId status"),
            EnhedsIder = IdListe(List.Select(BygEnheder, each List.Contains({"6", "7"}, [status])), "id_lokalId") &
                (if Type = "3" then IdListe(e[Enheder], "id_lokalId") else {}),
            Fund = List.Combine({Direkte, AnlaegVia("bygning", BygIder, "Tilknyttet bygning"),
                AnlaegVia("enhed", EnhedsIder, "Tilknyttet enhed")}),
            Navne = {"Anlaegsnummer", "Klassifikation", "BBRstatus", "Driftskode", "HusnummerID"},
            Samlet = SamlObjekter(Fund, Felter, Navne, "AnlaegsID")
        in
            Table.AddColumn(Samlet, "Anlægstype", each
                if [Klassifikation] = null then "Klassifikation mangler"
                else Record.FieldOrDefault(Anlaegstyper, [Klassifikation], "Ukendt kode " & [Klassifikation]), type text),

    TjekJordstykker = (e as record, byg as table) as text =>
        if e[Type] <> "1" then "Kun for samlet fast ejendom"
        else let
            Jord = e[Jordstykker],
            Kontrol = if List.IsEmpty(Jord[Ider]) then error "Ingen jordstykkereference i BBR"
                      else e[JordBygninger],
            Ekstra = List.Difference(List.Distinct(IdListe(Kontrol, "id_lokalId")), byg[BygningsID]),
            KunGrund = List.Difference(byg[BygningsID], IdListe(Kontrol, "id_lokalId"))
        in
            if e[ManglendeJord] > 0 then "Kontrollér: " & Text.From(e[ManglendeJord]) & " grund(e) uden jordstykkereference"
            else if List.IsEmpty(Ekstra) and List.IsEmpty(KunGrund) then "Samme bygnings-ID via grund og jordstykke" & Jord[Note]
            else "Kontrollér: " & Text.From(List.Count(Ekstra)) & " kun via jordstykke; " &
                 Text.From(List.Count(KunGrund)) & " kun via grund" & Jord[Note],

    Kontroller = (t as table) as table =>
        let resultat = Table.Buffer(t)
        in if Table.IsEmpty(Table.SelectRowsWithErrors(resultat)) then resultat
           else error "Kontrollér BBR-data: modstridende værdier eller en fejl i en række",

    Opslag = (bfe as text) as record =>
        let
            Gyldigt = Text.Length(bfe) <= 15 and Text.Select(bfe, {"0".."9"}) = bfe and not Text.StartsWith(bfe, "0"),
            Ejendom = if Gyldigt then Ejendomsdata(bfe) else error "Ugyldigt BFE-nummer",
            Byg = try Kontroller(Bygningsdetaljer(Ejendom)),
            Anl = try Kontroller(Anlaegsdetaljer(Ejendom)),
            Antal = if Byg[HasError] then null else Table.RowCount(Byg[Value]),
            Delvis = if Anl[HasError] then false else Ejendom[Type] = "1" and Ejendom[ManglendeJord] > 0,
            AntalAnlaeg = if Anl[HasError] or Delvis then null else Table.RowCount(Anl[Value]),
            Jordkontrol = try TjekJordstykker(Ejendom, Byg[Value]),
            Opfoerte = if Anl[HasError] or Delvis then null else List.Count(List.Select(Anl[Value][BBRstatus], each _ = "6"))
        in
            [Antal = Antal, Opslagsstatus = if Byg[HasError] then Byg[Error][Message]
                else if Antal = 0 then "Ingen opførte bygninger fundet" else "OK",
             Bygninger = if Byg[HasError] then null else MedAdresse(Byg[Value], "Bygningsadresse"),
             AntalAnlaeg = AntalAnlaeg, OpfoerteAnlaeg = Opfoerte,
             Anlaegsstatus = if Anl[HasError] then Anl[Error][Message]
                else if Delvis then "Delvist opslag: jordstykkereference mangler for en eller flere grunde"
                else if AntalAnlaeg = 0 then "Ingen anlæg fundet"
                else if Opfoerte < AntalAnlaeg then "Kontrollér anlæg med anden BBR-status" else "OK",
             TekniskeAnlaeg = if Anl[HasError] then null else MedAdresse(Anl[Value], "Anlaegsadresse"),
             Bygningskontrol = if Byg[HasError] then "Bygningsopslag uafklaret"
                 else if Jordkontrol[HasError] then "Kontrol uafklaret: " & Jordkontrol[Error][Message]
                 else Jordkontrol[Value]],

    Input = Table.FromColumns({Valgte}, type table [BFE = text]),
    MedOpslag = Table.AddColumn(Input, "Resultat", each Opslag([BFE])),
    Output = Table.ExpandRecordColumn(MedOpslag, "Resultat", {"Antal", "Opslagsstatus", "Bygninger", "AntalAnlaeg", "OpfoerteAnlaeg", "Anlaegsstatus", "TekniskeAnlaeg", "Bygningskontrol"})
in
    Table.AddColumn(Output, "OpslagstidUTC", each Tid, type text)
