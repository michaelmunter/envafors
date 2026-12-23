let
    // false henter hele tabellen. true er en prøve med det første nummer.
    KunFoerste = false,
    Kilde = Excel.CurrentWorkbook(){[Name = "BFE_liste"]}[Content],
    BfeTekst = (v as any) as nullable text =>
        if v = null then null
        else if v is number then Number.ToText(v, "0.################", "en-US")
        else Text.Trim(Text.From(v, "da-DK")),
    MedCVR = if Table.HasColumns(Kilde, "CVR") then Kilde else Table.AddColumn(Kilde, "CVR", each null),
    Noegler = Table.TransformColumns(Table.SelectColumns(MedCVR, {"BFE", "CVR"}),
        {{"BFE", BfeTekst, type nullable text}, {"CVR", BfeTekst, type nullable text}}),
    MedBFE = Table.SelectRows(Noegler, each [BFE] <> null and [BFE] <> ""),
    MedRaekke = Table.AddIndexColumn(MedBFE, "Raekke", 0, 1, Int64.Type),
    PrBFE = Table.Group(MedRaekke, {"BFE"}, {
        {"CVR", each
            let Numre = List.Sort(List.Distinct(List.RemoveItems([CVR], {null, ""})), Comparer.Ordinal)
            in if List.IsEmpty(Numre) then null else Text.Combine(Numre, ", "), type nullable text},
        {"FoersteRaekke", each List.Min([Raekke]), Int64.Type}}),
    IArkorden = Table.SelectColumns(Table.Sort(PrBFE, {{"FoersteRaekke", Order.Ascending}}), {"BFE", "CVR"}),
    Input = if KunFoerste then Table.FirstN(IArkorden, 1) else IArkorden,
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
                        else if register = "DAR" then Web.Contents("https://graphql.datafordeler.dk/DAR/v3", Indstillinger)
                        else if register = "EBR" then Web.Contents("https://graphql.datafordeler.dk/EBR/v1", Indstillinger)
                        else error ("Ukendt register " & register)),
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
                    Tjek = List.AllTrue(List.Transform(Poster, each List.Contains(gruppe, Record.Field(_, felt))))
                in
                    if not Tjek then error ("Uoverensstemmelse i ID ved " & entitet) else Poster
        in
            List.Buffer(List.Combine(List.Transform(Grupper, HentGruppe))),
    IdListe = (poster as list, felt as text) as list => List.Transform(poster, each Record.Field(_, felt)),
    Livscyklus = [
        #"1" = "Start", #"2" = "Projekteret", #"3" = "Under opførelse", #"4" = "Sagsgrund",
        #"5" = "Oprettet", #"6" = "Opført", #"7" = "Gældende", #"8" = "Godkendt",
        #"9" = "Afsluttet", #"10" = "Historisk", #"11" = "Fejlregistreret", #"12" = "Midlertidig afsluttet",
        #"13" = "Delvis afsluttet", #"14" = "Henlagt", #"15" = "Modtaget", #"16" = "Under behandling",
        #"17" = "Fejl", #"18" = "Udført", #"19" = "Foreløbig", #"20" = "BoM-sag modtaget",
        #"21" = "BoM-sag under behandling", #"22" = "Fejl i BoM-sag", #"23" = "BoM-sag udført"
    ],
    Drift = [#"1" = "I drift", #"2" = "Ikke i drift"],
    Kodetekst = (kode as nullable text, navne as record) as text =>
        if Text.Trim(kode ?? "") = "" then "Ikke oplyst"
        else kode & " - " & Record.FieldOrDefault(navne, kode, "Ukendt kode"),

    // Hver søgevej kan lykkes uafhængigt. Bevar fund fra andre veje ved en fejl.
    SamlVeje = (veje as list) as record =>
        let
            Svar = List.Buffer(List.Transform(veje, each
                let t = try List.Buffer([Poster]), navn = [Navn]
                in if t[HasError] then [Poster = {}, Fejl = navn & ": " & t[Error][Message]]
                   else [Poster = t[Value], Fejl = null]))
        in
            [Poster = List.Combine(IdListe(Svar, "Poster")), Fejl = List.RemoveNulls(IdListe(Svar, "Fejl"))],

    BygFelter = "id_lokalId status grund jordstykke ejerlejlighed husnummer byg007Bygningsnummer byg021BygningensAnvendelse",
    BygningerVia = (felt as text, ider as list, vej as text) as list =>
        List.Transform(Via("BBR_Bygning", felt, ider, BygFelter), each Record.AddField(_, "Kobling", vej)),

    // Det er relationen til ejendommen, der skal gælde på opslagstidspunktet.
    Relationer = (entitet as text, felt as text, ider as list, andetFelt as text) as record =>
        let
            Poster = Via(entitet, felt, ider, felt & " " & andetFelt & " status"),
            Aktuelle = List.Select(Poster, each not List.Contains({"9", "10", "11", "14"}, [status])),
            MedId = List.Select(Aktuelle, each Text.Trim(Record.Field(_, andetFelt) ?? "") <> ""),
            Uafklaret = List.Count(MedId) <> List.Count(Aktuelle) or List.AnyTrue(List.Transform(Poster,
                each not List.Contains({null, "7", "9", "10", "11", "14"}, [status])))
        in
            [Ider = IdListe(MedId, andetFelt), Kilder = IdListe(MedId, felt), Uafklaret = Uafklaret,
             Note = if Uafklaret then " (kontrollér relation til BFE)"
                    else if List.Contains(IdListe(MedId, "status"), null) then " (mindst én relation for BFE mangler status)" else ""],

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
            GrundIder = IdListe(List.Select(Grunde, each not List.Contains({"9", "10", "11", "14"}, [status])), "id_lokalId"),
            Bpfg = Relationer("BBR_BygningEjendomsrelation", "bygningPaaFremmedGrund", Ider, "bygning"),
            Enhedsrelation = Relationer("BBR_EnhedEjendomsrelation", "ejerlejlighed", Ider, "enhed"),
            Enheder = Via("BBR_Enhed", "id_lokalId", Enhedsrelation[Ider], "id_lokalId status bygning enh020EnhedensAnvendelse"),
            EnhedsBygninger = List.RemoveItems(IdListe(Enheder, "bygning"), {null, ""}),
            EgneBygninger = BygningerVia("ejerlejlighed", Ider, "Bygning tilknyttet ejerlejlighed"),
            Jord = Relationer("BBR_GrundJordstykke", "grund", GrundIder, "jordstykke"),
            // En sagsgrund kan være en sagsversion af en allerede dækket grund.
            ManglerJord = List.Difference(List.Distinct(GrundIder), Jord[Kilder]),
            Sagsniveauer = Via("BBR_Sagsniveau", "sagsdataGrund",
                IdListe(List.Select(Grunde, each [status] = "4" and List.Contains(ManglerJord, [id_lokalId])), "id_lokalId"),
                "sagsdataGrund stamdataGrund status"),
            DaekketViaStamgrund = (grundId as text) as logical =>
                let
                    Sag = List.Select(Grunde, each [id_lokalId] = grundId),
                    Niveauer = List.Select(Sagsniveauer, each [sagsdataGrund] = grundId and
                        not List.Contains({"9", "10", "11", "14"}, [status])),
                    StamIder = List.Distinct(IdListe(Niveauer, "stamdataGrund"))
                in
                    List.Count(Sag) = 1 and Sag{0}[status] = "4" and
                    List.Count(StamIder) = 1 and List.AllTrue(List.Transform(Niveauer, each [status] = "5")) and
                    List.Contains(Jord[Kilder], StamIder{0}) and
                    List.AnyTrue(List.Transform(Grunde, each [id_lokalId] = StamIder{0} and [status] = "7" and
                        [bestemtFastEjendom] = Sag{0}[bestemtFastEjendom])),
            GrundByg = BygningerVia("grund", GrundIder, "På ejendommens grund"),
            JordByg = BygningerVia("jordstykke", Jord[Ider], "Via jordstykke" & Jord[Note]),
            BpfgByg = BygningerVia("id_lokalId", Bpfg[Ider], "Bygning på fremmed grund" & Bpfg[Note]),
            EnhedByg = BygningerVia("id_lokalId", EnhedsBygninger, "Bygning med enhed i ejerlejlighed" & Enhedsrelation[Note]),
            Byg = SamlVeje(
                if Ejertype = "1" then {
                    [Navn = "Grund", Poster = GrundByg], [Navn = "Jordstykke", Poster = JordByg]}
                else if Ejertype = "2" then {
                    [Navn = "Bygning på fremmed grund", Poster = BpfgByg]}
                else if Ejertype = "3" then {
                    [Navn = "Ejerlejlighed", Poster = EgneBygninger],
                    [Navn = "Ejerlejlighedens enheder", Poster = EnhedByg]}
                else error "Ukendt ejendomstype i BBR"),
            ManglerId = (forventede as list, fund as list) as logical =>
                not List.IsEmpty(List.Difference(List.Distinct(forventede), IdListe(fund, "id_lokalId"))),
            Daekning = try (
                if Ejertype = "1" then
                    if List.IsEmpty(GrundIder) then "Ingen gældende, foreløbig eller sagsgrund knyttet til BFE"
                    else if List.AnyTrue(List.Transform(Grunde, each not List.Contains({"4", "7", "9", "10", "11", "14", "19"}, [status])))
                        then "BBR-grund med uafklaret status"
                    else if Jord[Uafklaret] or not List.AllTrue(List.Transform(ManglerJord, DaekketViaStamgrund))
                        then "Jordstykkereference mangler eller er uafklaret"
                    else null
                else if Ejertype = "2" and (Bpfg[Uafklaret] or ManglerId(Bpfg[Ider], BpfgByg)) then "Uafklaret bygningsrelation"
                else if Ejertype = "3" and (Enhedsrelation[Uafklaret] or ManglerId(Enhedsrelation[Ider], Enheder) or
                    List.Count(EnhedsBygninger) <> List.Count(Enheder) or ManglerId(EnhedsBygninger, EnhedByg))
                    then "Uafklaret relation mellem ejerlejlighed, enhed og bygning"
                else null)
        in
            [Type = Ejertype, Ider = Ider, Grunde = GrundIder, Bygninger = Byg[Poster], Bygningsfejl = Byg[Fejl],
             Jordstykker = Jord, GrundBygninger = GrundByg, JordBygninger = JordByg, EgneBygninger = EgneBygninger,
             Enheder = Enheder, Enhedsrelation = Enhedsrelation,
             Daekning = if Daekning[HasError] then Daekning[Error][Message] else Daekning[Value]],

    FindAdresse = (id as nullable text, optional fuldAdresse as nullable logical) as record =>
        let
            Entitet = if fuldAdresse = true then "DAR_Adresse" else "DAR_Husnummer",
            Felt = if fuldAdresse = true then "adressebetegnelse" else "adgangsadressebetegnelse",
            Fund = List.Buffer(Hent("DAR", Entitet, "id_lokalId: { eq: " & Literal(id) & " }", "id_lokalId status " & Felt)),
            Match = if List.Count(Fund) = 1 then Fund{0} else null,
            Tekst = if Match = null then null else Record.Field(Match, Felt)
        in
            if id = null or id = "" then [Adresse = null, Adressestatus = "Husnummer-ID mangler"]
            else if List.IsEmpty(Fund) then [Adresse = null, Adressestatus = "Ingen DAR-post"]
            else if Match = null or Match[id_lokalId] <> id then error "Uventet ID eller flere DAR-poster"
            else if Match[status] <> "3" then [Adresse = null, Adressestatus = "Kontrollér DAR-status " & Text.From(Match[status] ?? "ukendt")]
            else if Text.Trim(Tekst ?? "") = "" then [Adresse = null, Adressestatus = "Adressetekst mangler"]
            else [Adresse = Tekst, Adressestatus = "OK"],

    Ejendomsadresse = (bfe as text) as record =>
        let
            Fund = List.Buffer(Hent("EBR", "EBR_Ejendomsbeliggenhed",
                "bestemtFastEjendomBFENr: { eq: " & Literal(bfe) & " }, status: { eq: ""gældende"" }",
                "bestemtFastEjendomBFENr adresseLokalId husnummerLokalId betegnelse")),
            Post = if List.IsEmpty(Fund) then error "Ingen gældende ejendomsbeliggenhed i EBR"
                   else if List.Count(Fund) <> 1 or Fund{0}[bestemtFastEjendomBFENr] <> bfe
                       then error "Uventet BFE eller flere gældende ejendomsbeliggenheder i EBR"
                   else Fund{0},
            AdresseId = Text.Trim(Post[adresseLokalId] ?? ""),
            HusnummerId = Text.Trim(Post[husnummerLokalId] ?? ""),
            Betegnelse = Text.Trim(Post[betegnelse] ?? ""),
            Svar = if AdresseId <> "" and HusnummerId <> "" then error "EBR udpeger både en adresse og et husnummer"
                   else if AdresseId <> "" then FindAdresse(AdresseId, true)
                   else if HusnummerId <> "" then FindAdresse(HusnummerId)
                   else if Betegnelse <> "" then [Adresse = Betegnelse, Adressestatus = "Beliggenhedsbetegnelse fra EBR"]
                   else [Adresse = null, Adressestatus = "Adresse og beliggenhedsbetegnelse mangler i EBR"],
            // Evaluer begge felter inden for try, så en tjenestefejl kun rammer adressen.
            Tjek = try (if Value.Is(Svar[Adresse], type nullable text) and Value.Is(Svar[Adressestatus], type text)
                       then Svar else error "Uventet svar på ejendommens adresse")
        in
            if Tjek[HasError] then [Adresse = null, Adressestatus = Tjek[Error][Message]] else Tjek[Value],

    GyldigtBFE = (nr as text) as logical => nr <> "" and Text.Length(nr) <= 15 and
        Text.Select(nr, {"0".."9"}) = nr and not Text.StartsWith(nr, "0"),

    Korttabel = (filter as text, matcher as function) as table =>
        let
            HentSide = (fra as number, forrigeId as nullable number) as record =>
                let
                    Svar = Json.Document(Web.Contents("https://kort.vd.dk", [
                        RelativePath = "server/rest/services/Grunddata/Matriklen_gaeldende/MapServer/20/query",
                        Query = [where = filter, outFields = "BFEnummer,JordstykkeId,Matrikelnummer,Ejerlavsnavn",
                            returnGeometry = "true", outSR = "4326", orderByFields = "JordstykkeId,ObjectID",
                            resultOffset = Text.From(fra, "en-US"), resultRecordCount = "50", f = "json"]])),
                    Poster = if Record.HasFields(Svar, "error") then error "Matrikelkortets opslag fejlede" else Svar[features],
                    Flere = Svar[exceededTransferLimit]? = true
                in
                    if List.IsEmpty(Poster) and Flere then error "Matrikelkortet mangler en resultatside"
                    else if forrigeId <> null and not List.IsEmpty(Poster) and Poster{0}[attributes][JordstykkeId] <= forrigeId
                         then error "Matrikelkortets resultatsider overlapper"
                    else if not List.IsEmpty(Poster) and (Svar[spatialReference][wkid] <> 4326 or Svar[geometryType] <> "esriGeometryPolygon")
                         then error "Uventet koordinatsystem eller geometri i matrikelkortet"
                    else [Poster = Poster, Flere = Flere, Naeste = fra + List.Count(Poster),
                          SidsteId = if Flere then List.Last(Poster)[attributes][JordstykkeId] else null],
            Fund = List.Buffer(List.Combine(List.Generate(
                () => HentSide(0, null), each _ <> null, each if [Flere] then HentSide([Naeste], [SidsteId]) else null, each [Poster]))),
            Ider = List.Transform(Fund, each [attributes][JordstykkeId]),
            Valgte = if List.Contains(Ider, null) or List.Count(List.Distinct(Ider)) <> List.Count(Fund) then
                         error "Manglende eller gentaget jordstykke-ID i matrikelkortet"
                     else if not List.AllTrue(List.Transform(Fund, each matcher([attributes]))) then
                         error "Matrikelkortet returnerede et jordstykke uden for opslaget"
                     else Fund,
            Punktraekker = (poster as list) as list =>
                let
                    Flader = List.Transform(poster, each [geometry]),
                    Indhold = Uri.BuildQueryString([sr = "4326", polygons = Text.FromBinary(Json.FromValue(Flader), TextEncoding.Utf8), f = "json"]),
                    Svar = Json.Document(Web.Contents("https://kort.vd.dk", [
                        RelativePath = "server/rest/services/Utilities/Geometry/GeometryServer/labelPoints",
                        Headers = [#"Content-Type" = "application/x-www-form-urlencoded"], Content = Text.ToBinary(Indhold, TextEncoding.Utf8)])),
                    Punkter = if Record.HasFields(Svar, "error") then error "Korttjenesten kunne ikke danne et punkt" else Svar[labelPoints],
                    Raekke = (i as number) as record =>
                        let
                            A = poster{i}[attributes], P = Punkter{i},
                            GPS = if P[y] is number and P[x] is number and Number.Abs(P[y]) <= 90 and Number.Abs(P[x]) <= 180
                                  then Number.ToText(P[y], "0.0000000", "en-US") & "," & Number.ToText(P[x], "0.0000000", "en-US")
                                  else error "Ugyldige GPS-koordinater fra korttjenesten"
                        in
                            [BFE = BfeTekst(A[BFEnummer]), JordstykkeId = A[JordstykkeId],
                             Nr = A[Matrikelnummer], Ejerlav = A[Ejerlavsnavn], GPS = GPS]
                in
                    if List.Count(Punkter) <> List.Count(poster) then error "Antal kortpunkter afviger fra antal jordstykker"
                    else List.Transform(List.Positions(poster), Raekke),
            Raekker = List.Combine(List.Transform(List.Split(Valgte, 50), Punktraekker)),
            // Materialisér kun de fem skalarfelter. Polygonerne bruges alene i dette kortopslag.
            Tabel = Table.Buffer(Table.FromRecords(Raekker,
                type table [BFE = nullable text, JordstykkeId = number, Nr = text, Ejerlav = text, GPS = text]))
        in
            if Table.IsEmpty(Table.SelectRowsWithErrors(Tabel)) then Tabel else error "Ugyldig række i kortsvaret",

    DirekteKort = (numre as list) as table =>
        Korttabel("BFEnummer IN (" & Text.Combine(numre, ",") & ")", each List.Contains(numre, BfeTekst([BFEnummer]))),

    KortGruppe = (numre as list) as record =>
        let
            Svar = try DirekteKort(numre),
            Grupperet = Table.Group(Svar[Value], {"BFE"}, {{"Punkter", each _}})
        in
            if Svar[HasError] then Record.FromList(List.Repeat({[Fejl = Svar[Error][Message], Antal = List.Count(numre)]}, List.Count(numre)), numre)
            else Record.FromList(List.Transform(Grupperet[Punkter], each [Punkter = _]), Grupperet[BFE]),
    Kortindeks = Record.Combine(List.Transform(List.Split(List.Select(Input[BFE], GyldigtBFE), 50), KortGruppe)),

    MatrikelGPS = (bfe as text, betegnelse as text, underliggendeIder as function) as text =>
        let
            // EBR kan udpege en bestemt matrikel inden for en ejendom med flere jordstykker.
            Tekst = Text.Replace(Text.Lower(betegnelse, "da-DK"), "matr. nr.", "matr.nr."),
            Start = Text.PositionOf(Tekst, "matr.nr.", Occurrence.Last),
            HarNavn = Start >= 0,
            MedEndelse = if HarNavn then Text.Trim(Text.Range(Tekst, Start + Text.Length("matr.nr."))) else "",
            Matrikel = if Text.EndsWith(MedEndelse, ", m.fl.") then Text.Start(MedEndelse, Text.Length(MedEndelse) - Text.Length(", m.fl.")) else MedEndelse,
            Skel = Text.PositionOfAny(Matrikel, {" ", ",", "#(tab)"}),
            Nr = if Skel <= 0 then error "Matrikelnummer eller ejerlav mangler i EBR" else Text.Start(Matrikel, Skel),
            Ejerlav = Text.Trim(Text.Range(Matrikel, Skel), {" ", ",", "#(tab)"}),
            Svar = Record.FieldOrDefault(Kortindeks, bfe, null),
            Direkte = if Svar = null then null else if not Record.HasFields(Svar, "Fejl") then Svar[Punkter]
                      else if Svar[Antal] = 1 then error Svar[Fejl] else DirekteKort({bfe}),
            HentUnderlag = () as table =>
                let
                    Ider = underliggendeIder(not HarNavn),
                    HentJord = (idListe as list) as table =>
                        Korttabel("JordstykkeId IN (" & Text.Combine(idListe, ",") & ")", each List.Contains(idListe, BfeTekst([JordstykkeId]))),
                    Jord = Table.Combine(List.Transform(List.Split(Ider, 50), HentJord))
                in
                    if List.IsEmpty(Ider) then error "Ingen jordstykker med sikker tilknytning til dette BFE"
                    else if Table.RowCount(Jord) <> List.Count(Ider) then error "Ikke alle tilknyttede jordstykker findes i matrikelkortet"
                    else Jord,
            Alle = if Direkte <> null and not Table.IsEmpty(Direkte) then Direkte else HentUnderlag(),
            Navnematch = Table.SelectRows(Alle, each Text.Lower([Nr], "da-DK") = Nr and Text.Lower([Ejerlav], "da-DK") = Ejerlav),
            Valgte = if not HarNavn then Alle else if Table.RowCount(Navnematch) = 1 then Navnematch
                     else error "EBR-betegnelsen matcher ikke præcis ét af ejendommens jordstykker",
            Linjer = Table.Sort(Valgte, {{"JordstykkeId", Order.Ascending}})[GPS]
        in
            if List.Count(Linjer) > 254 then error "Over 254 koordinatpar. Excel tillader højst 253 linjeskift i en celle"
            else Text.Combine(Linjer, "#(lf)"),

    MedAdresse = (t as table, navn as text) as table =>
        let
            MedDAR = Table.AddColumn(t, "DAR", each
                let h = [HusnummerID], a = try (
                    let r = FindAdresse(h) in
                        if Value.Is(r[Adressestatus], type text) and Value.Is(r[Adresse], type nullable text)
                        then r else error "DAR returnerede uventede feltværdier")
                in if a[HasError] then [Adresse = null, Adressestatus = "DAR-opslag fejlede: " & a[Error][Message]] else a[Value]),
            Adresse = Table.AddColumn(MedDAR, navn, each [DAR][Adresse], type nullable text),
            MedStatus = Table.AddColumn(Adresse, "Adressestatus", each [DAR][Adressestatus], type text)
        in
            Table.RemoveColumns(MedStatus, {"DAR"}),

    SamlObjekter = (poster as list, felter as list, navne as list, idNavn as text) as table =>
        let
            Tabel = Table.FromRecords(poster, {"id_lokalId", "Kobling"} & felter),
            // Samme værdier via flere veje er én række. Afvigende varianter bevares.
            Grupper = Table.Group(Tabel, {"id_lokalId"} & felter, {
                {"Kobling", each Text.Combine(List.Sort(List.Distinct([Kobling])), " / "), type text}}),
            Navngivet = Table.RenameColumns(Grupper, {{"id_lokalId", idNavn}} & List.Zip({felter, navne}))
        in
            Table.AddColumn(Navngivet, "BBRstatustekst", each Kodetekst([BBRstatus], Livscyklus), type text),

    Bygningsdetaljer = (e as record) as table =>
        SamlObjekter(e[Bygninger], {"byg007Bygningsnummer", "byg021BygningensAnvendelse", "husnummer", "status"},
            {"Bygningsnummer", "Anvendelseskode", "HusnummerID", "BBRstatus"}, "BygningsID"),

    // BBR BygAnvendelse og EnhAnvendelse, hentet 16. december 2026.
    // Samme kode kan have forskellig betydning på en bygning og en enhed.
    // https://teknik.bbr.dk/kodelister/0/1/0/BygAnvendelse
    // https://teknik.bbr.dk/kodelister/0/1/0/EnhAnvendelse
    FaellesAnvendelser = [
            #"110" = "Stuehus til landbrugsejendom",
            #"120" = "Fritliggende enfamiliehus",
            #"121" = "Sammenbygget enfamiliehus",
            #"122" = "Fritliggende enfamiliehus i tæt-lav bebyggelse",
            #"131" = "Række-, kæde- og klyngehus",
            #"132" = "Dobbelthus",
            #"211" = "Stald til svin",
            #"212" = "Stald til kvæg, får mv.",
            #"213" = "Stald til fjerkræ",
            #"214" = "Minkhal",
            #"215" = "Væksthus",
            #"216" = "Lade til foder, afgrøder mv.",
            #"217" = "Maskinhus,  garage mv.",
            #"218" = "Lade til halm, hø mv.",
            #"223" = "Værksted",
            #"315" = "Havneanlæg",
            #"319" = "Andet transportanlæg",
            #"324" = "Butikscenter",
            #"325" = "Tankstation",
            #"331" = "Hotel, kro eller konferencecenter med overnatning",
            #"332" = "Bed & breakfast mv.",
            #"333" = "Restaurant, café og konferencecenter uden overnatning",
            #"334" = "Privat servicevirksomhed som frisør, vaskeri, netcafé mv.",
            #"411" = "Biograf, teater, koncertsted mv.",
            #"412" = "Museum",
            #"413" = "Bibliotek",
            #"415" = "Forsamlingshus",
            #"416" = "Forlystelsespark",
            #"421" = "Grundskole",
            #"422" = "Universitet",
            #"431" = "Hospital og sygehus",
            #"432" = "Hospice, behandlingshjem mv.",
            #"433" = "Sundhedscenter, lægehus, fødeklinik mv.",
            #"441" = "Daginstitution",
            #"442" = "Servicefunktion på døgninstitution",
            #"443" = "Kaserne",
            #"444" = "Fængsel, arresthus mv.",
            #"521" = "Feriecenter, center til campingplads mv.",
            #"532" = "Svømmehal",
            #"533" = "Idrætshal",
            #"534" = "Tribune i forbindelse med stadion",
            #"540" = "Kolonihavehus",
            #"585" = "Anneks i tilknytning til fritids- og sommerhus"
        ],
    Bygningsanvendelser = Record.Combine({FaellesAnvendelser, [
            #"130" = "(UDFASES) Række-, kæde-, eller dobbelthus (lodret adskillelse mellem enhederne).",
            #"140" = "Etagebolig-bygning, flerfamiliehus eller to-familiehus",
            #"150" = "Kollegium",
            #"160" = "Boligbygning til døgninstitution",
            #"185" = "Anneks i tilknytning til helårsbolig.",
            #"190" = "Anden bygning til helårsbeboelse",
            #"210" = "(UDFASES) Bygning til erhvervsmæssig produktion vedrørende landbrug, gartneri, råstofudvinding o. lign",
            #"219" = "Anden bygning til landbrug mv.",
            #"220" = "(UDFASES) Bygning til erhvervsmæssig produktion vedrørende industri, håndværk m.v. (fabrik, værksted o.lign.)",
            #"221" = "Bygning til industri med integreret produktionsapparat",
            #"222" = "Bygning til industri uden integreret produktionsapparat",
            #"229" = "Anden bygning til produktion",
            #"230" = "(UDFASES) El-, gas-, vand- eller varmeværk, forbrændingsanstalt m.v.",
            #"231" = "Bygning til energiproduktion",
            #"232" = "Bygning til energidistribution",
            #"233" = "Bygning til vandforsyning",
            #"234" = "Bygning til håndtering af affald og spildevand",
            #"239" = "Anden bygning til energiproduktion og forsyning",
            #"290" = "(UDFASES) Anden bygning til landbrug, industri etc.",
            #"310" = "(UDFASES) Transport- og garageanlæg (fragtmandshal, lufthavnsbygning, banegårdsbygning, parkeringshus). Garage med plads til et eller to køretøjer registreres med anvendelseskode 910",
            #"311" = "Bygning til jernbane- og busdrift",
            #"312" = "Bygning til luftfart",
            #"313" = "Bygning til parkering- og transportanlæg",
            #"314" = "Bygning til parkering af flere end to køretøjer i tilknytning til boliger",
            #"320" = "(UDFASES) Bygning til kontor, handel, lager, herunder offentlig administration",
            #"321" = "Bygning til kontor",
            #"322" = "Bygning til detailhandel",
            #"323" = "Bygning til lager",
            #"329" = "Anden bygning til kontor, handel og lager",
            #"330" = "(UDFASES) Bygning til hotel, restaurant, vaskeri, frisør og anden servicevirksomhed",
            #"339" = "Anden bygning til serviceerhverv",
            #"390" = "(UDFASES) Anden bygning til transport, handel etc",
            #"410" = "(UDFASES) Bygning til biograf, teater, erhvervsmæssig udstilling, bibliotek, museum, kirke o. lign.",
            #"414" = "Kirke eller anden bygning til trosudøvelse for statsanerkendte trossamfund",
            #"419" = "Anden bygning til kulturelle formål",
            #"420" = "(UDFASES) Bygning til undervisning og forskning (skole, gymnasium, forskningslabratorium o.lign.).",
            #"429" = "Anden bygning til undervisning og forskning",
            #"430" = "(UDFASES) Bygning til hospital, sygehjem, fødeklinik o. lign.",
            #"439" = "Anden bygning til sundhedsformål",
            #"440" = "(UDFASES) Bygning til daginstitution",
            #"449" = "Anden bygning til institutionsformål",
            #"451" = "Beskyttelsesrum",
            #"490" = "(UDFASES) Bygning til anden institution, herunder kaserne, fængsel o. lign.",
            #"510" = "Sommerhus",
            #"520" = "(UDFASES) Bygning til feriekoloni, vandrehjem o.lign. bortset fra sommerhus",
            #"522" = "Bygning med ferielejligheder til erhvervsmæssig udlejning",
            #"523" = "Bygning med ferielejligheder til eget brug",
            #"529" = "Anden bygning til ferieformål",
            #"530" = "(UDFASES) Bygning i forbindelse med idrætsudøvelse (klubhus, idrætshal, svømmehal o. lign.)",
            #"531" = "Klubhus i forbindelse med fritid og idræt",
            #"535" = "Bygning til træning og opstaldning af heste",
            #"539" = "Anden bygning til idrætformål",
            #"590" = "Anden bygning til fritidsformål",
            #"910" = "Garage",
            #"920" = "Carport",
            #"930" = "Udhus",
            #"940" = "Drivhus",
            #"950" = "Fritliggende overdækning",
            #"960" = "Fritliggende udestue",
            #"970" = "Tiloversbleven landbrugsbygning",
            #"990" = "Faldefærdig bygning",
            #"999" = "Ukendt bygning"
        ]}),
    Enhedsanvendelser = Record.Combine({FaellesAnvendelser, [
            #"130" = "(UDFASES) Række-, kæde- eller dobbelthus (lodret adskillelse mellem enhederne).",
            #"140" = "Bolig i etageejendom, flerfamiliehus eller to-familiehus",
            #"150" = "Kollegiebolig",
            #"160" = "Bolig i døgninstitution",
            #"185" = "Anneks i tilknytning til helårsbolig",
            #"190" = "Anden enhed til helårsbeboelse",
            #"210" = "(UDFASES) Erhvervsmæssig produktion vedrørende landbrug, skovbrug, gartneri, råstofudvinding og lign.",
            #"219" = "Anden enhed til landbrug mv.",
            #"220" = "(UDFASES) Erhvervsmæssig produktion vedrørende industri, håndværk m.v. (fabrik, værksted o. lign.)",
            #"221" = "Enhed til industri med integreret produktionsapparat",
            #"222" = "Enhed til industri uden integreret produktionsapparat",
            #"229" = "Anden enhed til produktion",
            #"230" = "(UDFASES) El-, gas-, vand- eller varmeværk, forbrændingsanstalt o. lign.",
            #"231" = "Enhed til energiproduktion",
            #"232" = "Enhed til energidistribution",
            #"233" = "Enhed til vandforsyning",
            #"234" = "Enhed til håndtering af affald og spildevand",
            #"239" = "Anden enhed til energiproduktion og forsyning",
            #"290" = "(UDFASES) Anden enhed til produktion og lager i forbindelse med landbrug, industri o. lign.",
            #"310" = "(UDFASES) Transport- og garageanlæg (fragtmandshal, lufthavnsbygning,banegårdsbygning o. lign.)",
            #"311" = "Enhed til jernbane- og busdrift",
            #"312" = "Enhed til luftfart",
            #"313" = "Enhed til parkerings- og transportanlæg",
            #"314" = "Enhed til parkering af flere end to køretøjer i tilknytning til boliger",
            #"320" = "(UDFASES) Engroshandel og lager.",
            #"321" = "Enhed til kontor",
            #"322" = "Enhed til detailhandel",
            #"323" = "Enhed til lager",
            #"329" = "Anden enhed til kontor, handel og lager",
            #"330" = "(UDFASES) Detailhandel m.v.",
            #"339" = "Anden enhed til serviceerhverv",
            #"340" = "(UDFASES) Pengeinstitut, forsikringsvirksomhed m.v.",
            #"350" = "(UDFASES) Kontor og liberale erhverv bortset fra offentlig administration  (kontorer for advokater, rådgivende ingeniører, klinikker o.lign.)",
            #"360" = "(UDFASES) Offentlig administration.",
            #"370" = "(UDFASES) Hotel, restauration, vaskeri, frisør og anden servicevirksomhed.",
            #"390" = "(UDFASES) Anden enhed til handel, transport etc.",
            #"410" = "(UDFASES) Biograf, teater, erhvervsmæssig udstilling m.v.",
            #"414" = "Kirke eller anden enhed til trosudøvelse for statsanerkendte trossamfund",
            #"419" = "Anden enhed til kulturelle formål",
            #"420" = "(UDFASES) Bibliotek, museum, kirke o. lign.",
            #"429" = "Anden enhed til undervisning og forskning",
            #"430" = "(UDFASES) Undervisning og forskning (skole, gymnasium, forskningslaboratorium).",
            #"439" = "Anden enhed til sundhedsformål",
            #"440" = "(UDFASES) Hospital, fødeklinik o. lign.",
            #"449" = "Anden enhed til institutionsformål",
            #"450" = "(UDFASES) Daginstitution.",
            #"451" = "Enhed til beskyttelsesrum",
            #"490" = "(UDFASES) Anden institution, herunder kaserne, fængsel m.v.",
            #"510" = "Sommerhus.",
            #"520" = "(UDFASES) Enhed til feriekoloni, vandrehjem o.lign. bortset fra sommerhus",
            #"522" = "Ferielejlighed til erhvervsmæssig udlejning",
            #"523" = "Ferielejlighed til eget brug",
            #"529" = "Anden enhed til ferieformål",
            #"530" = "(UDFASES) Enhed i forbindelse med idrætsudøvelse (klubhus, idrætshal, svømmehal o. lign.).",
            #"531" = "Klubhus i forbindelse med fritid- og idræt",
            #"535" = "Enhed til træning og opstaldning af heste",
            #"539" = "Anden enhed til idrætsformål",
            #"590" = "Anden enhed til fritidsformål"
        ]}),
    Anvendelsestekst = (vaerdier as list, betegnelser as record) as nullable text =>
        let
            Koder = List.Transform(vaerdier, each if _ = null then "" else Text.Trim(Text.From(_))),
            Kendte = List.Sort(List.Distinct(List.RemoveItems(Koder, {""})), Comparer.Ordinal),
            Tekster = List.Distinct(List.Transform(Kendte, each Record.FieldOrDefault(betegnelser, _, "Ukendt kode " & _))),
            MedUoplyst = if List.Contains(Koder, "") then Tekster & {"Uoplyst"} else Tekster
        in
            if List.IsEmpty(Kendte) then null else Text.Combine(MedUoplyst, " / "),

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
    Anlaegsopslag = (e as record) as record =>
        let
            Felter = {"tek007Anlaegsnummer", "tek020Klassifikation", "status", "tek110Driftstatus", "husnummer"},
            AnlaegVia = (felt as text, ider as list, vej as text) as list =>
                let poster = Via("BBR_TekniskAnlaeg", felt, ider, Text.Combine({"id_lokalId", felt} & Felter, " "))
                in List.Transform(poster, each Record.AddField(_, "Kobling", vej)),
            Type = e[Type],
            Direkte = if Type = "1" then {
                    [Navn = "Grund", Poster = AnlaegVia("grund", e[Grunde], "På ejendommens grund")],
                    [Navn = "Jordstykke", Poster = AnlaegVia("jordstykke", e[Jordstykker][Ider], "På grundens jordstykke" & e[Jordstykker][Note])]}
                else if Type = "2" then {
                    [Navn = "BPFG", Poster = AnlaegVia("bygningPaaFremmedGrund", e[Ider], "Direkte på BPFG")]}
                else if Type = "3" then {
                    [Navn = "Ejerlejlighed", Poster = AnlaegVia("ejerlejlighed", e[Ider], "Direkte på ejerlejlighed")],
                    [Navn = "Ejerlejlighedens enheder", Poster = AnlaegVia("enhed", e[Enhedsrelation][Ider], "På ejerlejlighedens enhed" & e[Enhedsrelation][Note])]}
                else error "Ukendt ejendomstype i BBR",
            // En enhed i en fælles bygning giver kun belæg for anlæg på den enhed.
            BygIder = IdListe(if Type = "3" then e[EgneBygninger] else e[Bygninger], "id_lokalId"),
            Enheder = Via("BBR_Enhed", "bygning", BygIder, "bygning id_lokalId"),
            Fund = SamlVeje(Direkte & {
                [Navn = "Bygning", Poster = AnlaegVia("bygning", BygIder, "Tilknyttet bygning")],
                [Navn = "Enhed", Poster = AnlaegVia("enhed", IdListe(Enheder, "id_lokalId"), "Tilknyttet enhed")]}),
            Navne = {"Anlaegsnummer", "Klassifikation", "BBRstatus", "Driftskode", "HusnummerID"},
            Samlet = SamlObjekter(Fund[Poster], Felter, Navne, "AnlaegsID"),
            MedDrift = Table.AddColumn(Samlet, "Driftstekst", each Kodetekst([Driftskode], Drift), type text),
            MedType = Table.AddColumn(MedDrift, "Anlægstype", each
                if [Klassifikation] = null then "Klassifikation mangler"
                else Record.FieldOrDefault(Anlaegstyper, [Klassifikation], "Ukendt kode " & [Klassifikation]), type text)
        in
            [Detaljer = MedType, Fejl = Fund[Fejl]],

    TjekJordstykker = (e as record) as record =>
        if e[Type] <> "1" then [Tekst = "Kun for samlet fast ejendom", Afvigelse = false, OpfoerteAfviger = false]
        else let
            Grund = List.Distinct(IdListe(e[GrundBygninger], "id_lokalId")),
            Jord = List.Distinct(IdListe(e[JordBygninger], "id_lokalId")),
            Ekstra = List.Difference(Jord, Grund),
            KunGrund = List.Difference(Grund, Jord),
            Afvigelse = not List.IsEmpty(Ekstra) or not List.IsEmpty(KunGrund),
            OpfoerteIder = (poster as list) as list => List.Distinct(IdListe(List.Select(poster, each [status] = "6"), "id_lokalId")),
            Grund6 = OpfoerteIder(e[GrundBygninger]),
            Jord6 = OpfoerteIder(e[JordBygninger])
        in
            [Tekst = (if Afvigelse then "Forskellige bygninger ved de to opslag (" & Text.From(List.Count(Ekstra)) &
                " kun via jordstykke, " & Text.From(List.Count(KunGrund)) & " kun via grund)"
                else "Samme bygnings-ID via grund og jordstykke") & e[Jordstykker][Note], Afvigelse = Afvigelse,
             OpfoerteAfviger = not List.IsEmpty(List.Difference(Grund6, Jord6)) or not List.IsEmpty(List.Difference(Jord6, Grund6))],

    Kontroller = (t as table) as table =>
        let resultat = Table.Buffer(t)
        in if Table.IsEmpty(Table.SelectRowsWithErrors(resultat)) then resultat
           else error "Kontrollér BBR-data: fejl i en række",

    Bestand = (detaljer as table, id as text) as record =>
        let
            Ider = List.Distinct(Table.Column(detaljer, id)),
            Opfoerte = List.Distinct(Table.Column(Table.SelectRows(detaljer, each [BBRstatus] = "6"), id)),
            Ukendt = List.AnyTrue(List.Transform(detaljer[BBRstatus], each not Record.HasFields(Livscyklus, _ ?? ""))),
            Varianter = Table.RowCount(detaljer) > List.Count(Ider),
            AndenStatus = if Varianter then Table.Column(Table.SelectRows(detaljer, each [BBRstatus] <> "6"), id) else {},
            Modstrid = not List.IsEmpty(List.Intersect({Opfoerte, AndenStatus})),
            Uafklaret = List.RemoveNulls({if Ukendt then "BBR-status mangler eller er ukendt" else null,
                if Modstrid then "Samme BBR-ID står både som opført og med en anden status" else null})
        in
            [Alle = List.Count(Ider), Opfoerte = List.Count(Opfoerte), Uafklaret = Uafklaret, Varianter = Varianter],

    Opslag = (bfe as text) as record =>
        let
            Gyldigt = GyldigtBFE(bfe),
            Adr = if Gyldigt then Ejendomsadresse(bfe) else [Adresse = null, Adressestatus = "Ugyldigt BFE-nummer"],
            Ejendom = if Gyldigt then Ejendomsdata(bfe) else error "Ugyldigt BFE-nummer",
            // Kun hvis kortet savner direkte jordstykker, bruges BBR-relationer for BPFG/ejerlejligheder.
            UnderliggendeIder = (kraevAlle as logical) as list =>
                let
                    Opfoerte = List.Select(Ejendom[Bygninger], each [status] = "6"),
                    AktiveEnheder = List.Select(Ejendom[Enheder], each List.Contains({"6", "7"}, [status])),
                    Enhedsbygninger = IdListe(AktiveEnheder, "bygning"),
                    Relevante = if Ejendom[Type] = "2" then Opfoerte else List.Select(Opfoerte,
                        each List.Contains(Ejendom[Ider], [ejerlejlighed]) or List.Contains(Enhedsbygninger, [id_lokalId])),
                    Ider = List.Distinct(IdListe(Relevante, "jordstykke")),
                    Kendte = List.Select(Ider, each _ is text and GyldigtBFE(_))
                in
                    if not List.Contains({"2", "3"}, Ejendom[Type]) then {}
                    else if Ejendom[Daekning] <> null or not List.IsEmpty(Ejendom[Bygningsfejl]) then error "Uafklaret bygningsrelation til jordstykket"
                    else if kraevAlle and List.Count(Ider) <> List.Count(Kendte) then error "Jordstykke-ID mangler eller er ugyldigt på en tilknyttet bygning"
                    else List.Sort(Kendte, Comparer.Ordinal),
            Betegnelse = if Adr[Adressestatus] = "Beliggenhedsbetegnelse fra EBR" then Adr[Adresse] else "",
            GPS = try (if Gyldigt then MatrikelGPS(bfe, Betegnelse, UnderliggendeIder) else null),
            Byg = try Kontroller(Bygningsdetaljer(Ejendom)),
            Anlaegsdata = Anlaegsopslag(Ejendom),
            Anl = try Kontroller(Anlaegsdata[Detaljer]),
            Jordkontrol = try (let k = TjekJordstykker(Ejendom) in
                if Value.Is(k[Tekst], type text) then k else error "Uventet kontroltekst"),
            Jordnote = if Jordkontrol[HasError] then "Bygningskontrol: " & Jordkontrol[Error][Message]
                else if Jordkontrol[Value][Afvigelse] then Jordkontrol[Value][Tekst] else null,
            BygKontrol = if Jordkontrol[HasError] or Jordkontrol[Value][OpfoerteAfviger] then Jordnote else null,
            Daekning = Ejendom[Bygningsfejl] & List.RemoveNulls({Ejendom[Daekning]}),
            BygBestand = if Byg[HasError] then null else Bestand(Byg[Value], "BygningsID"),
            AnlBestand = if Anl[HasError] then null else Bestand(Anl[Value], "AnlaegsID"),
            Bygningsnoter = if Byg[HasError] then {Byg[Error][Message]} else List.Distinct(Daekning & List.RemoveNulls({BygKontrol}) & BygBestand[Uafklaret]),
            Anlaegsveje = if Anl[HasError] then {Anl[Error][Message]} else List.Distinct(Daekning & Anlaegsdata[Fejl]),
            Anlaegsnoter = if Anl[HasError] then Anlaegsveje else Anlaegsveje & AnlBestand[Uafklaret],
            Antal = if List.IsEmpty(Bygningsnoter) then BygBestand[Opfoerte] else null,
            AntalAnlaeg = if List.IsEmpty(Anlaegsveje) then AnlBestand[Alle] else null,
            Opfoerte = if List.IsEmpty(Anlaegsnoter) then AnlBestand[Opfoerte] else null,
            Anvendelse = try (
                if Ejendom[Type] = "3" then Anvendelsestekst(IdListe(List.Select(Ejendom[Enheder],
                    each List.Contains({"6", "7"}, [status])), "enh020EnhedensAnvendelse"), Enhedsanvendelser)
                else Anvendelsestekst(Table.SelectRows(Byg[Value], each [BBRstatus] = "6")[Anvendelseskode], Bygningsanvendelser)),
            Bemaerkninger = if not Gyldigt then {"Ugyldigt BFE-nummer"} else List.Distinct(List.RemoveNulls({
                if Adr[Adresse] = null then Adr[Adressestatus] else null,
                if GPS[HasError] then "GPS: " & GPS[Error][Message] else null,
                if Jordnote <> BygKontrol then Jordnote else null,
                if not Byg[HasError] and BygBestand[Varianter] then "Samme bygnings-ID har flere varianter. Se Bygninger" else null,
                if not Anl[HasError] and AnlBestand[Varianter] then "Samme anlægs-ID har flere varianter. Se Tekniske anlæg" else null,
                if Antal = null then "Antal opførte bygninger uafklaret: " & Text.Combine(Bygningsnoter, ". ") else null,
                if Opfoerte = null then "Antal opførte anlæg uafklaret: " & Text.Combine(Anlaegsnoter, ". ") else null,
                if Anvendelse[HasError] then (if Byg[HasError] then null else "Anvendelse: " & Anvendelse[Error][Message])
                    else if Anvendelse[Value] = null and ((Antal <> null and Antal > 0) or Ejendom[Type] = "3")
                         then "Anvendelse uoplyst i BBR" else null})),
            Note = if List.IsEmpty(Bemaerkninger) then null else Text.Combine(Bemaerkninger, ". ")
        in
            [Adresse = Adr[Adresse], GPS = if GPS[HasError] then null else GPS[Value], Bemærkning = Note, Anvendelse = if Anvendelse[HasError] then null else Anvendelse[Value],
             Antal = Antal, Opslagsstatus = if Antal = null then Text.Combine(Bygningsnoter, ". ")
                else if Antal = 0 then "Ingen opførte bygninger fundet" else "OK",
             Bygninger = if Byg[HasError] then null else MedAdresse(Byg[Value], "Bygningsadresse"),
             AntalAnlaeg = AntalAnlaeg, OpfoerteAnlaeg = Opfoerte,
             Anlaegsstatus = if Opfoerte = null then Text.Combine(Anlaegsnoter, ". ")
                else if AntalAnlaeg = 0 then "Ingen anlæg fundet"
                else if Opfoerte < AntalAnlaeg then "Der findes anlægsregistreringer med anden BBR-status" else "OK",
             TekniskeAnlaeg = if Anl[HasError] then null else MedAdresse(Anl[Value], "Anlaegsadresse"),
             Bygningskontrol = if Jordkontrol[HasError] then "Kontrol uafklaret: " & Jordkontrol[Error][Message]
                 else Jordkontrol[Value][Tekst]],

    MedOpslag = Table.AddColumn(Input, "Resultat", each Opslag([BFE])),
    Output = Table.ExpandRecordColumn(MedOpslag, "Resultat", {"Adresse", "GPS", "Bemærkning", "Anvendelse", "Antal", "Opslagsstatus", "Bygninger", "AntalAnlaeg", "OpfoerteAnlaeg", "Anlaegsstatus", "TekniskeAnlaeg", "Bygningskontrol"})
in
    Table.AddColumn(Output, "OpslagstidUTC", each Tid, type text)
