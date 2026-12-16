# Bygningsadresser til Excel

- [BBR GraphQL på Datafordeleren](https://datafordeler.dk/dataoversigt/bygnings-og-boligregistret-bbr/bbr-graphql/) beskriver adgangen til BBR-data.
- [Datafordelerens eksempel på kobling af BBR og DAR](https://confluence.kds.dk/pages/viewpage.action?pageId=193921225) viser, hvordan man finder en bygnings husnummer i Danmarks Adresseregister. Vejledningen blev opdateret den 21. maj 2026.

Links kontrolleret 11. december 2026 kl. 11.05 CET (UTC+01).

## Ejendomme og bygninger i hver sit ark

| Ark | Hvad viser én række? | Foreslåede kolonner |
|---|---|---|
| Ejendomme | Ét BFE-nummer fra listen | BFE-nummer, antal fundne bygninger, opslagsstatus |
| Bygninger | Én bygning knyttet til ét BFE-nummer | BFE-nummer, bygningsnummer, bygningsadresse, anvendelseskode, kobling, adressestatus og opslagstid |

Har en ejendom tre bygninger, får den én række i **Ejendomme** og tre i **Bygninger**. Filtrér på BFE-nummeret for at se dem samlet. To bygninger kan have samme adresse, og en bygning kan mangle adresse. Behold bygningsrækken i begge tilfælde. Antallet i **Ejendomme** tæller forskellige BBR-bygnings-ID’er for det pågældende BFE. Skriv kun nul efter et fuldført opslag uden fund. Ved fejl eller ufuldstændigt opslag står antallet tomt, og opslagsstatus viser årsagen.

Hvis I vil tilføje egne oplysninger, kan de stå i en separat Excel-tabel med BBR-bygnings-ID som nøgle. Power Query kan hente dem ind på den rigtige bygningsrække ved hver opdatering. Oplysninger om en bestemt kobling mellem ejendom og bygning får både BFE-nummer og bygnings-ID som nøgle.

## Hent bygninger fra arket bfe-numre

**Gør kolonne A til en Excel-tabel.** Skriv `BFE` i A1 på arket `bfe-numre`. Markér fra A1 til det sidste nummer, tryk **Ctrl+T**, og vælg **Tabellen har overskrifter**. Under **Tabeldesign → Tabelnavn** giver du tabellen navnet `BFE_liste`. Er området allerede en tabel, kan du nøjes med at kontrollere navn og overskrift. Nye numre kan tilføjes i tabellens næste række. Koden læser kun kolonnen `BFE`, springer tomme celler over og slår hvert forskelligt nummer op én gang.

**Opret forespørgslen BFEopslag.** I Excel til Windows vælger du **Data → Hent data → Fra andre kilder → Tom forespørgsel**. Åbn **Avanceret editor**, og erstat indholdet med [hele Power Query-koden i BFEopslag.pq](windows/BFEopslag.pq). På GitHub kan koden kopieres med kopiknappen ved filen. Navngiv forespørgslen `BFEopslag`. Vælg **Luk og indlæs til… → Opret kun forbindelse**. Brug samme **Web API**-nøgle som i de fungerende BBR- og DAR-opslag, hvis Excel spørger.

**Opret arket Bygninger.** Opret endnu en tom forespørgsel. Indsæt koden nedenfor i Avanceret editor, navngiv forespørgslen `Bygninger`, og vælg **Luk og indlæs til… → Tabel → Nyt regneark**. Giv arket navnet `Bygninger`. BFE viser, hvilken ejendom rækken hører til. Bygnings-ID og husnummer-ID bruges i baggrunden til optælling og adresseopslag. `Kobling` viser eksempelvis, om bygningen ligger på ejendommens grund eller indeholder en enhed i en ejerlejlighed.

```powerquery
let
    Fund = Table.SelectRows(BFEopslag, each [Antal] <> null and [Antal] > 0),
    Valg = Table.SelectColumns(Fund, {"BFE", "OpslagstidUTC", "Bygninger"}),
    Felter = {"Bygningsnummer", "Bygningsadresse", "Anvendelseskode", "Kobling", "Adressestatus"}
in
    Table.ExpandTableColumn(Valg, "Bygninger", Felter)
```

Hvis arket allerede er oprettet, kan du nøjes med at redigere linjen `Felter` i forespørgslen **Bygninger** som vist ovenfor og vælge **Luk og indlæs**. Eventuelle Excel-formler, der henviser direkte til en af de fjernede kolonner i den indlæste tabel, skal tilpasses først.

**Opret arket Ejendomme til kontrol.** Brug endnu en tom forespørgsel, og indsæt linjen nedenfor i Avanceret editor. Kald forespørgslen og resultatarket `Ejendomme`. Her får hvert undersøgt BFE en række, også ved nul fund, ukendt BFE eller fejl.

```powerquery
Table.RemoveColumns(BFEopslag, {"Bygninger"})
```

**Kontrollér første nummer, og kør derefter hele listen.** Ved første kørsel vælger `KunFoerste = true` det første udfyldte nummer fra kolonne A. Kontrollér BFE, antal, bygningsnumre og adresser for én kendt ejendom, gerne med flere bygninger. Åbn så **BFEopslag → Avanceret editor**, ret `KunFoerste = true` til `KunFoerste = false`, og vælg **Data → Opdater alle**. Kontrollér **Opslagsstatus** i Ejendomme og **Adressestatus** i Bygninger. `Antal` tæller bygninger, også når adressen mangler.

**Afstem det samlede antal.** Sammenlign antallet af datarækker i **Bygninger** med summen af `Antal` i **Ejendomme** fra samme udtræk. Gennemgå tomme antal og opslagsfejl særskilt. For at tælle unikke bygninger på tværs af hele listen skal du tælle forskellige `BygningsID` i grunddataene. Samme bygning kan optræde ved flere BFE-numre. Afstemningen kontrollerer optællingen. Stikprøver mod BBR-meddelelser for kendte ejendomme kan desuden vise, om de forventede bygninger er kommet med.

**Afgrænsning.** Listeopslaget bruger opdateringstidspunktet i UTC som både registreringstid og virkningstid. Det følger alle svarsider og gældende BBR-ejendomsrelationer (status 7). For samlet fast ejendom følger det gældende grunde til opførte bygninger (status 6). For bygninger på fremmed grund følger det bygningsrelationen. For ejerlejligheder følger det både direkte bygningsrelationer og bygninger, der rummer en tilknyttet enhed med status 6 eller 7. Ved en tidsmæssigt gældende hjælperelation uden livscyklusstatus vises et forbehold i kolonnen **Kobling**. En relation via grunden eller enheden beskriver en fysisk tilknytning. Ejerskab kræver særskilt belæg. Adressekolonnen bruger bygningens husnummer-ID og DAR’s gældende adressetekst (status 3).

**Kontrolgrundlag.** Felter, filtre og sidemarkører er kontrolleret mod de publicerede [BBR-](https://datafordeler.dk/GraphQLSchema/BBR.graphql) og [DAR-skemaer](https://datafordeler.dk/GraphQLSchema/DAR.graphql). Det uafhængige review pegede på, at ét BFE kan have flere BBR-ejendomsrelationer, og at den samme bygning kan nås ad to veje. Koden behandler alle relationer og samler sammenfaldende bygninger pr. BFE og bygnings-ID. Se [BBR’s ejendomstyper](https://teknik.bbr.dk/kodelister/0/1/0/Ejendomstype), [BBR’s livscyklus](https://teknik.bbr.dk/kodelister/0/1/0/Livscyklus) og [DAR’s statuskoder](https://danmarksadresser.dk/adressedata/kodelister/livscyklus/). Opslag 14. december 2026 kl. 11.37 CET. BBR- og DAR-prøverne nedenfor er afprøvet i Excel. Hele kæden fra brugerens BFE-liste afventer første kontrol i arbejdsbogen.

## Test forbindelsen til BBR i Excel

Hent én bygningspost i Slagelse Kommune (kommunekode 0330). Prøven bruger et fast tidspunkt, 23. marts 2025 kl. 12 UTC, så opslaget kan gentages. Feltet `husnummer` er en reference til Danmarks Adresseregister (DAR). Selve adresseteksten kræver et efterfølgende opslag.

1. Åbn Excel til Windows. Gå til **Data → Hent data → Fra andre kilder → Tom forespørgsel**. Du kan også åbne den tidligere forespørgsel til redigering.
2. Vælg **Avanceret editor**, erstat hele indholdet med koden nedenfor, og vælg **Udført**.
3. Når Excel beder om legitimationsoplysninger, vælg **Web API**. Indsæt nøglen fra dit private IT-system i feltet **Nøgle**, og vælg **Opret forbindelse**. Hvis du bliver bedt om at vælge niveau, kan du bruge `https://graphql.datafordeler.dk/`.

```powerquery
let
    Opslag = "{
        BBR_Bygning(
            first: 1
            registreringstid: ""2025-03-23T12:00:00Z""
            virkningstid: ""2025-03-23T12:00:00Z""
            where: { kommunekode: { eq: ""0330"" } }
        ) {
            nodes { id_lokalId kommunekode husnummer }
        }
    }",
    Svar = Web.Contents(
        "https://graphql.datafordeler.dk/BBR/v3",
        [
            ApiKeyName = "apiKey",
            Query = [query = Opslag],
            ManualStatusHandling = {400}
        ]
    ),
    Json = Json.Document(Svar),
    Fejl = Record.FieldOrDefault(Json, "errors", {}),
    Bygninger =
        if List.IsEmpty(Fejl) then Json[data][BBR_Bygning][nodes]
        else error Text.Combine(List.Transform(Fejl, each [message]), " | "),
    Tabel = Table.FromRecords(
        Bygninger,
        type table [id_lokalId = text, kommunekode = text, husnummer = nullable text]
    )
in
    Tabel
```

**Når opslaget lykkes**, viser forhåndsvisningen én række med et bygnings-ID og kommunekode `0330`. Husnummerreferencen kan være tom. Vælg **Luk og indlæs** for at sætte tabellen i arket. En tom tabel betyder, at forespørgslen gav nul poster.

**Hvis Excel afviser nøglen eller husker et tidligere login**, åbn **Data → Hent data → Indstillinger for datakilde → Globale tilladelser**. Find posten for `graphql.datafordeler.dk`, og vælg **Rediger tilladelser** for at ændre legitimationsoplysningerne til **Web API**. Hvis posten kun gælder den gamle sti `/BBR/v3/schema`, så angiv legitimationsoplysninger på ny for den nye forespørgsel. Ved andre fejl er fejlkoden og den første linje af fejlteksten nyttige til fejlfinding. Fjern en eventuel nøgle eller URL med nøgle fra teksten, før du deler den.

Opslaget bruger HTTP GET. Power Query koder GraphQL-teksten som URL-parameter og tilføjer nøglen fra Excels legitimationsoplysninger. Se afsnittet *Send query* i [Datafordelerens dokumentation](https://confluence.kds.dk/pages/viewpage.action?pageId=187105434), [BBR-eksemplerne i transitionsguiden](https://datafordeler.dk/media/5iyjgjvp/brugervejledning-transitionsguide-for-entitetsbaserede-graphql-tjenester.pdf) og [Microsofts vejledning om Web.Contents](https://learn.microsoft.com/en-us/powerquery-m/web-contents). Dokumentationen er læst 14. december 2026 kl. 11.11 CET.

## Vis bygningsadressen i Excel

Føj en adressekolonne til den bygningsrække, du allerede har hentet. Kolonnen bruger værdien i `husnummer` som ID til et opslag i Danmarks Adresseregister. Opslaget bruger samme dato og klokkeslæt som BBR-prøven ovenfor.

1. Åbn den fungerende BBR-forespørgsel i Power Query. Vælg **Tilføj kolonne → Brugerdefineret kolonne**.
2. Kald kolonnen **Bygningsadresse**. Indsæt hele formlen nedenfor i formelfeltet, og vælg **OK**.
3. Hvis Excel spørger om adgang til DAR, vælg **Web API**, og brug samme nøgle som til BBR. Vælg **Luk og indlæs**, når du kan se adressen i forhåndsvisningen.

```powerquery
let
    HusnummerId = [husnummer],
    FindAdresse = (id as text) as nullable text =>
        let
            IdSomTekst = Text.FromBinary(Json.FromValue(id), TextEncoding.Utf8),
            Opslag = "{
                DAR_Husnummer(
                    first: 2
                    registreringstid: ""2025-03-23T12:00:00Z""
                    virkningstid: ""2025-03-23T12:00:00Z""
                    where: { id_lokalId: { eq: " & IdSomTekst & " } }
                ) {
                    nodes { id_lokalId adgangsadressebetegnelse }
                }
            }",
            Svar = Json.Document(Web.Contents(
                "https://graphql.datafordeler.dk/DAR/v3",
                [
                    ApiKeyName = "apiKey",
                    Query = [query = Opslag],
                    ManualStatusHandling = {400}
                ]
            )),
            Fejl = Record.FieldOrDefault(Svar, "errors", {}),
            Fund = if List.IsEmpty(Fejl) then Svar[data][DAR_Husnummer][nodes]
                   else error Text.Combine(List.Transform(Fejl, each [message]), " | ")
        in
            if List.IsEmpty(Fund) then error "DAR fandt ingen post for dette ID på prøvens tidspunkt."
            else if List.Count(Fund) <> 1 then error "DAR returnerede flere poster for samme ID."
            else if Fund{0}[id_lokalId] <> id then error "DAR returnerede et andet ID end det søgte."
            else Fund{0}[adgangsadressebetegnelse]
in
    if HusnummerId = null or HusnummerId = "" then null else FindAdresse(HusnummerId)
```

Kolonnen viser vejnavn, husnummer, eventuelt supplerende bynavn, postnummer og postby. En tom celle betyder, at BBR-rækken mangler en husnummerreference, eller at DAR-posten mangler adresseteksten. Viser cellen **Error**, kan du klikke på fejlen for at se årsagen.

Koblingen og adressefeltet er beskrevet i [Datafordelerens eksempel, side 24](https://datafordeler.dk/media/5iyjgjvp/brugervejledning-transitionsguide-for-entitetsbaserede-graphql-tjenester.pdf#page=24) og i [DAR’s beskrivelse af Husnummer](https://grunddatamodel.datafordeler.dk/objekttypekatalog/Danmarks%20Adresseregister/Husnummer.html). Kilder læst 14. december 2026 kl. 11.16 CET.
