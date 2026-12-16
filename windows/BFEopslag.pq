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
            Opfoerte = if List.AnyTrue(List.Transform(Fund, each Text.Trim([status] ?? "") = ""))
                then error "BBR-status mangler for en bygning. Antal opførte bygninger er uafklaret."
                else List.Select(Fund, each [status] = "6")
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
            Enheder = Via("BBR_Enhed", "id_lokalId", Enhedsrelation[Ider], "id_lokalId status bygning enh020EnhedensAnvendelse"),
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

    TjekJordstykker = (e as record, byg as table) as record =>
        if e[Type] <> "1" then [Tekst = "Kun for samlet fast ejendom", Afvigelse = false]
        else let
            Jord = e[Jordstykker],
            Kontrol = if List.IsEmpty(Jord[Ider]) then error "Ingen jordstykkereference i BBR"
                      else e[JordBygninger],
            Ekstra = List.Difference(List.Distinct(IdListe(Kontrol, "id_lokalId")), byg[BygningsID]),
            KunGrund = List.Difference(byg[BygningsID], IdListe(Kontrol, "id_lokalId")),
            Resultat =
                if e[ManglendeJord] > 0 then [Tekst = "Jordstykkereference mangler for " & Text.From(e[ManglendeJord]) & " grund(e)", Afvigelse = true]
                else if List.IsEmpty(Ekstra) and List.IsEmpty(KunGrund) then
                    [Tekst = "Samme bygnings-ID via grund og jordstykke" & Jord[Note], Afvigelse = false]
                else [Tekst = "Forskellige bygninger ved de to opslag (" & Text.From(List.Count(Ekstra)) & " kun via jordstykke, " &
                        Text.From(List.Count(KunGrund)) & " kun via grund)" & Jord[Note], Afvigelse = true]
        in
            Resultat,

    Kontroller = (t as table) as table =>
        let resultat = Table.Buffer(t)
        in if Table.IsEmpty(Table.SelectRowsWithErrors(resultat)) then resultat
           else error "Kontrollér BBR-data: modstridende værdier eller en fejl i en række",

    Opslag = (bfe as text) as record =>
        let
            Gyldigt = Text.Length(bfe) <= 15 and Text.Select(bfe, {"0".."9"}) = bfe and not Text.StartsWith(bfe, "0"),
            Adr = if Gyldigt then Ejendomsadresse(bfe) else [Adresse = null, Adressestatus = "Ugyldigt BFE-nummer"],
            Ejendom = if Gyldigt then Ejendomsdata(bfe) else error "Ugyldigt BFE-nummer",
            Byg = try Kontroller(Bygningsdetaljer(Ejendom)),
            Anl = try Kontroller(Anlaegsdetaljer(Ejendom)),
            Anvendelse = try (
                if Ejendom[Type] = "3" then Anvendelsestekst(IdListe(Ejendom[Enheder], "enh020EnhedensAnvendelse"), Enhedsanvendelser)
                else Anvendelsestekst(Byg[Value][Anvendelseskode], Bygningsanvendelser)),
            Antal = if Byg[HasError] then null else Table.RowCount(Byg[Value]),
            Delvis = if Anl[HasError] then false else Ejendom[Type] = "1" and Ejendom[ManglendeJord] > 0,
            AntalAnlaeg = if Anl[HasError] or Delvis then null else Table.RowCount(Anl[Value]),
            Jordkontrol = try (let k = TjekJordstykker(Ejendom, Byg[Value]) in
                if Value.Is(k[Tekst], type text) then k else error "Uventet kontroltekst"),
            Anlaegsfejl = if Anl[HasError] then Anl[Error][Message]
                else if Delvis then "Delvist anlægsopslag: jordstykkereference mangler"
                else if List.AnyTrue(List.Transform(Anl[Value][BBRstatus], each Text.Trim(_ ?? "") = ""))
                    then "BBR-status mangler for et anlæg. Antal opførte anlæg er uafklaret."
                else null,
            OpfoertePoster = if Anl[HasError] then null else Table.SelectRows(Anl[Value], each [BBRstatus] = "6"),
            Opfoerte = if Anlaegsfejl <> null then null else Table.RowCount(OpfoertePoster),
            Bemaerkninger = if not Gyldigt then {"Ugyldigt BFE-nummer"} else List.RemoveNulls({
                if Adr[Adresse] = null then Adr[Adressestatus] else null,
                if Byg[HasError] then "Bygningsopslag: " & Byg[Error][Message]
                    else if Jordkontrol[HasError] then "Bygningskontrol: " & Jordkontrol[Error][Message]
                    else if Jordkontrol[Value][Afvigelse] then Jordkontrol[Value][Tekst] else null,
                Anlaegsfejl,
                if Anvendelse[HasError] then (if Byg[HasError] then null else "Anvendelse: " & Anvendelse[Error][Message])
                    else if Anvendelse[Value] = null and (Antal > 0 or Ejendom[Type] = "3")
                         then "Anvendelse uoplyst i BBR" else null}),
            Note = if List.IsEmpty(Bemaerkninger) then null else Text.Combine(Bemaerkninger, ". ")
        in
            [Adresse = Adr[Adresse], Bemærkning = Note, Anvendelse = if Anvendelse[HasError] then null else Anvendelse[Value],
             Antal = Antal, Opslagsstatus = if Byg[HasError] then Byg[Error][Message]
                else if Antal = 0 then "Ingen opførte bygninger fundet" else "OK",
             Bygninger = if Byg[HasError] then null else MedAdresse(Byg[Value], "Bygningsadresse"),
             AntalAnlaeg = AntalAnlaeg, OpfoerteAnlaeg = Opfoerte,
             Anlaegsstatus = if Anlaegsfejl <> null then Anlaegsfejl
                else if AntalAnlaeg = 0 then "Ingen anlæg fundet"
                else if Opfoerte < AntalAnlaeg then "Der findes også anlægsregistreringer med anden BBR-status" else "OK",
             TekniskeAnlaeg = if Anl[HasError] then null else MedAdresse(OpfoertePoster, "Anlaegsadresse"),
             Bygningskontrol = if Byg[HasError] then "Bygningsopslag uafklaret"
                 else if Jordkontrol[HasError] then "Kontrol uafklaret: " & Jordkontrol[Error][Message]
                 else Jordkontrol[Value][Tekst]],

    Input = Table.FromColumns({Valgte}, type table [BFE = text]),
    MedOpslag = Table.AddColumn(Input, "Resultat", each Opslag([BFE])),
    Output = Table.ExpandRecordColumn(MedOpslag, "Resultat", {"Adresse", "Bemærkning", "Anvendelse", "Antal", "Opslagsstatus", "Bygninger", "AntalAnlaeg", "OpfoerteAnlaeg", "Anlaegsstatus", "TekniskeAnlaeg", "Bygningskontrol"})
in
    Table.AddColumn(Output, "OpslagstidUTC", each Tid, type text)
