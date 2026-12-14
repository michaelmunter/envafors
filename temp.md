# Bygningsadresser til Excel

- [BBR GraphQL på Datafordeleren](https://datafordeler.dk/dataoversigt/bygnings-og-boligregistret-bbr/bbr-graphql/) beskriver adgangen til BBR-data.
- [Datafordelerens eksempel på kobling af BBR og DAR](https://confluence.kds.dk/pages/viewpage.action?pageId=193921225) viser, hvordan man finder en bygnings husnummer i Danmarks Adresseregister. Vejledningen blev opdateret den 21. maj 2026.

Links kontrolleret 11. december 2026 kl. 11.05 CET (UTC+01).

## Ejendomme og bygninger i hver sit ark

| Ark | Hvad viser én række? | Foreslåede kolonner |
|---|---|---|
| Ejendomme | Ét BFE-nummer fra listen | BFE-nummer, antal fundne bygninger, opslagsstatus |
| Bygninger | Én bygning knyttet til ét BFE-nummer | BFE-nummer, BBR-bygnings-ID, bygningsnummer, bygningsadresse, anvendelse |

Har en ejendom tre bygninger, får den én række i **Ejendomme** og tre i **Bygninger**. Filtrér på BFE-nummeret for at se dem samlet. To bygninger kan have samme adresse, og en bygning kan mangle adresse. Behold bygningsrækken i begge tilfælde. Antallet i **Ejendomme** tæller forskellige BBR-bygnings-ID’er for det pågældende BFE. Skriv kun nul efter et fuldført opslag uden fund. Ved fejl eller ufuldstændigt opslag står antallet tomt, og opslagsstatus viser årsagen.

Hvis I vil tilføje egne oplysninger, kan de stå i en separat Excel-tabel med BBR-bygnings-ID som nøgle. Power Query kan hente dem ind på den rigtige bygningsrække ved hver opdatering. Oplysninger om en bestemt kobling mellem ejendom og bygning får både BFE-nummer og bygnings-ID som nøgle.

Dette er den foreslåede struktur for BFE-listen. Prøven nedenfor henter fortsat én bygning ud fra kommunekoden. Opslaget fra BFE til bygninger skal afprøves, før arkene kan fyldes fra listen.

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
