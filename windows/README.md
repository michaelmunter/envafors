# Genskab datagrundlaget i Excel på Windows 11

Brug Excel til at importere, forme og kontrollere data. Værktøjet hedder **Power Query** og ligger under **Data → Hent data**. I editorens liste **Anvendte trin** kan du klikke på hvert trin og se, hvordan tabellen ændrer sig. Du kan begynde med ét JSON-svar fra browseren. Det korte script `Get-Labs.ps1` kan bruges til at hente mange Labs-svar, hvis virksomheden godkender det. [Microsofts vejledning til Power Query](https://support.microsoft.com/en-us/excel/about-power-query-in-excel)

Opret arbejdsbogen og CVR-listen på virksomhedens side. Fastlæg afgrænsningen med virksomhedens egne oplysninger og offentlige opslag. Brug fx CVR's registreringshistorik til at finde direkte forgængere. Gem de offentlige kildesvar og virksomhedens kontrolnoter på et godkendt drev. Notér CVR, kilde-URL, opslagstid med tidszone, udfald og eventuelt filnavn for hvert opslag. Ved sammenligning med et andet udtræk bruges kun data og et miljø, som virksomheden har godkendt.

## Start med ét Labs-svar

1. Find et selskab i CVR. Hvis SK Vand indgår i dit udsnit, kan du prøve CVR `27736033`. Åbn [Labs-svaret for SK Vand](https://api.labs.matriklen.dk/CvrEjerskaber?cvr=27736033), og gem selve JSON-svaret som `27736033.json`. CVR fremgår af URL'en og bruges som filnavn. Kontrollér i VS Code, at filen indeholder et JSON-objekt med listerne `ejer` og `administrerer`.
2. I Excel vælger du **Data → Hent data → Fra fil → Fra JSON**. Åbn filen i Power Query-editoren. Hvis Excel allerede har foldet noget ud, kan du se råstrukturen i det første trin under **Anvendte trin**. Fjern de senere, automatisk foreslåede trin for at følge vejledningen her.
3. Gør JSON-objektet til en tabel med **Into Table**, hvis knappen vises. Alternativt kan du vise formellinjen under **Vis → Formellinje**, trykke på **fx** og sætte `Record.ToTable(...)` omkring referencen til forrige trin. Hvis Excel indsætter `= Kilde`, skriver du `= Record.ToTable(Kilde)`. Tabellen har nu to rækker og kolonnerne `Name` og `Value`. Omdøb `Name` til `role`.
4. Vælg **Tilføj kolonne → Brugerdefineret kolonne**. Navngiv kolonnen `cvr` og skriv det søgte CVR i anførselstegn, fx `"27736033"`. Tilføj også `antal` med formlen `List.Count([Value])`. Afstem antallet med begge lister. Gem denne forespørgsel som `LabsLister`, så også et svar med to tomme lister er synligt.
5. Højreklik på `LabsLister` og vælg **Reference**. Navngiv den nye forespørgsel `LabsRelationer`. Filtrér `antal` til over nul. Brug dobbeltpilen i `Value` og vælg **Udvid til nye rækker**. Du får én række pr. observation. `cvr` og `role` følger med på hver række.
6. Brug dobbeltpilen i `Value` igen og vælg `bfe`, `status`, `virkningFra`, `faktiskEjerandel` og `tinglystEjerandel`. Fjern præfiks på feltnavnene, hvis Excel tilbyder det. De to andele er hver et lille objekt. Udvid hver for sig, og behold et særskilt kolonnenavn til hver tæller og nævner. Sæt CVR, BFE og den oprindelige dato til tekst, og fjern et automatisk datatype-trin, hvis Excel har omskrevet dem.
7. Vælg **Luk og indlæs**. Tæl relationerne efter rolle, og sammenhold dem med `LabsLister`. Behold alle rækker, også når et BFE optræder flere gange. Behold `virkningFra` som kildens dato. Brug et særskilt BFE-opslag, hvis du skal kende overtagelses- eller tinglysningsdatoen.

Brug et svar med poster til første udfoldning, så Excel kan vise felterne. Afprøv derefter et gyldigt tomt svar i `LabsLister`. Det har to tællinger på nul og giver ingen relationer. Et manglende opslag, et afslag eller et svar med forkert struktur har sit eget udfald i loggen. [JSON-import i Excel](https://support.microsoft.com/en-us/excel/import-data-from-data-sources-power-query?redirectsourcepath=%252fen-us%252farticle%252fha104019829) · [Udfoldning i Power Query](https://support.microsoft.com/en-us/excel/work-with-a-list-record-or-table-structured-column-power-query)

### Bevar forskellen på udeladt felt, null og nul

Ved sammenligning med et andet udtræk skal du registrere andelens tilstand **før** trin 6. Tilføj en brugerdefineret kolonne, mens `Value` stadig indeholder én observation pr. række.

```powerquery
let
    felt = "tinglystEjerandel",
    andel = Record.FieldOrDefault([Value], felt, null)
in
    if not Record.HasFields([Value], felt) then "missing"
    else if andel = null then "null"
    else if Value.Is(andel, type record)
        and Record.HasFields(andel, {"tæller", "nævner"})
        and Value.Is(andel[tæller], type number)
        and Value.Is(andel[nævner], type number)
        and andel[tæller] >= 0 and andel[nævner] > 0
        and Number.RoundDown(andel[tæller]) = andel[tæller]
        and Number.RoundDown(andel[nævner]) = andel[nævner]
    then "present" else "invalid"
```

Giv kolonnen navnet `registered_share_state`. Gentag med `faktiskEjerandel` og navnet `actual_share_state`. En andel på 0/1 får tilstanden `present`. Undersøg `invalid` i originalen, og behold markeringen til gennemgang. Hvis en ugyldig andelsværdi hindrer udfoldning, kan den sættes til `null` i arbejdstrinnet efter markeringen. Hvis feltvælgeren i trin 6 mangler et felt, kan du først tilføje en brugerdefineret kolonne med `Record.SelectFields([Value], {"bfe", "status", "virkningFra", "faktiskEjerandel", "tinglystEjerandel"}, MissingField.UseNull)` og udfolde den i stedet. Behold tilstandene fra trinnet før dette, så et udeladt felt fortsat kan skelnes fra `null`. [Microsofts vejledning til Record.HasFields](https://learn.microsoft.com/en-us/powerquery-m/record-hasfields)

## Hent flere Labs-svar

Gem ét svar pr. CVR i en mappe, som kun rummer Labs-svar fra samme udtræk. Browseren kan bruges til hvert opslag. Ved mange opslag kan du lave en UTF-8-fil i VS Code med overskriften `cvr` og ét ottecifret CVR pr. linje. Kør derefter det godkendte hentetrin fra PowerShell i mappen med scriptet.

```powershell
powershell.exe -NoProfile -File .\Get-Labs.ps1 -ScopeCsv .\scope.csv -OutputFolder .\run-01
```

Vælg en ny resultatmappe for hver kørsel. Scriptet gemmer svarbytes i `labs` og skriver `lookups.csv` med URL, tidspunkt, HTTP-status, udfald og eventuelt filnavn og SHA-256. `downloaded` betyder HTTP 200 og en gemt fil. I Power Query kontrollerer du svarstrukturen og tæller posterne. Et afslag eller en fejl bliver registreret, og scriptet fortsætter med de øvrige CVR'er. Ved mindst én fejl returnerer det statuskode 2. Sammenhold loggen med CVR-listen, før du bruger et udtræk.

I Excel vælger du **Data → Hent data → Fra fil → Fra mappe → Transformér data**. Filtrér til filtypen `.json` og den præcise mappesti, hvis visningen også har fundet undermapper. Behold `Name` og `Content`. Tilføj `cvr` med `Text.BeforeDelimiter([Name], ".")`, og afstem filnavnene med henteloggen.

Tilføj kolonnen `Lister` med `Record.ToTable(Json.Document([Content]))`. Udvid `Lister` til `Name` og `Value` med præfiks, så filnavnets `Name` bevares. Omdøb `Lister.Name` til `role` og `Lister.Value` til `Value`. Kontrollér, at hvert svar har præcis rollerne `ejer` og `administrerer`, og at begge værdier er lister. Fortsæt med optællingen i trin 4 ovenfor. Du har allerede kolonnen `cvr`. Hvis **Fra JSON** mangler, kan du også bruge denne metode på en mappe med én fil. Ved nye kildesvar i samme mappe kan **Data → Opdatér alle** genbruge trinnene. Gem det tidligere udtræk særskilt, hvis det skal kunne genskabes. [Microsofts vejledning til mappeimport](https://support.microsoft.com/en-gb/excel/import-data-from-a-folder-with-multiple-files-power-query)

## Virk og CVR

Ét gateway-svar kan bruges til både virksomhedsoplysninger og P-enheder. Åbn `https://datacvr.virk.dk/gateway/virksomhed/hentVirksomhed?cvrnummer=<CVR>&locale=da` i browseren. Gem JSON midlertidigt i en særskilt CVR-mappe på et godkendt drev. Kontrollér `stamdata.cvrnummer` mod det søgte nummer. Gatewayen kan fungere i browseren, selv når et direkte opslag fra et andet værktøj giver adgangsafslag. Fulde svar kan indeholde flere oplysninger end dem, der bruges i arbejdsbogen.

- **Virksomheder.** Importér via **Fra JSON** for én virksomhed. Behold trinnet med det oprindelige objekt. Ved flere filer bruges samme mappemetode som for Labs, men den brugerdefinerede kolonne `Svar` har formlen `Json.Document([Content])`. Behold kildesporet pr. fil. Åbn eller udvid `stamdata`, og vælg CVR, navn, status, startdato og ophørsdato. Binavne ligger under `udvidedeOplysninger.binavne`. Behold listen, eller saml dens værdier med `Text.Combine([binavne], "|")` for at sammenligne med projektets binavne.
- **P-enheder.** Lav en selvstændig forespørgsel fra det samme oprindelige svar. Gå til `produktionsenheder`. Kontrollér og tæl både `aktiveProduktionsenheder` og `ophoerteProduktionsenheder`. Gør de to lister til separate rækker, som ved Labs. Fra en mappe kan du gøre det med `Record.ToTable(Record.SelectFields([Svar][produktionsenheder], {"aktiveProduktionsenheder", "ophoerteProduktionsenheder"}))`. Behold navnet på listen som status, og udvid listens poster til rækker. Hver post har sit eget `stamdata` med CVR, P-nummer, navn, adresse og datoer. Udvid `hovedbranche` for branchekode og titel. Kontrollér P-postens CVR mod opslaget. Brug `active` og `closed` som status ved sammenligning med projektets tabel.
- **Legale ejere.** Brug den offentlige CVR-visning `https://datacvr.virk.dk/enhed/virksomhed/<CVR>`. Åbn **Ejerforhold** og **Ophørt ejerskab**, og kontrollér ejerens CVR via ejerlinket. Registrér kapital- og stemmeandele og deres perioder manuelt. Gatewayen kan udelade ejerdata, der er synlige i disse paneler. Hvis gatewayen ikke kan læses, kan virksomhed og P-enheder også kontrolleres i enhedsvisningen. Åbn de ophørte poster særskilt og notér udfaldet for hver visning. [Eksempel på en offentlig CVR-visning](https://datacvr.virk.dk/enhed/virksomhed/27736033)

## Sammenlign i Excel

Sammenhold CVR-lister, datoer og opslagsudfald først. En manglende kilde skal gennemgås som sådan. Hvis sammenligningsfilen er en CSV, brug **Fra tekst/CSV**, vælg filens kodning og skilletegn, og behold identifikatorer og originale datoer som tekst. Vælg de samme felter, kolonnenavne og typer i de to forespørgsler. Brug samme repræsentation for tomme celler, mens andelstilstandene bevares. I projektets relationstabel hedder `status` og `virkningFra` fx `source_status` og `virkning_fra_original`. Andelens tæller og nævner hedder `actual_share_numerator` og `actual_share_denominator` for faktisk andel, og `registered_share_numerator` og `registered_share_denominator` for tinglyst andel. Brug CVR og P-nummer til at undersøge en P-enhed. For ejendomsrelationer bevares også rolle, status, virkningsdato og andele.

Hvis der kan forekomme dubletter, skal sammenligningen tælle dem. Giv rækker fra virksomhedens udtræk to brugerdefinerede talkolonner med værdierne `1` og `0`, fx `virksomhed_antal` og `reference_antal`. Brug `0` og `1` i den anden tabel. Vælg **Tilføj forespørgsler som ny**, og vælg derefter **Gruppér efter → Avanceret**. Gruppér efter alle sammenligningsfelter, og summér de to talkolonner. Tilføj `[virksomhed_antal] <> [reference_antal]`, og filtrér til sande værdier. Åbn de offentlige kilder for at afgøre hver forskel. [Tilføj forespørgsler](https://support.microsoft.com/en-us/excel/append-queries-power-query) · [Gruppér rækker](https://support.microsoft.com/en-us/excel/group-rows-of-data-power-query)

Kontrollér anlæg og driftsroller særskilt. Find fx anlæggets id i Jupiter eller PULS, og følg matriklen til BFE. Registrér hvilken rolle den konkrete kilde viser.

Excel-trinnene er gennemgået uafhængigt mod Microsofts vejledning og kildernes struktur. Hentescriptet er afprøvet med PowerShell 7 på Mac med et udfyldt svar, et tomt svar og et simuleret afslag. Pilottrinnet på virksomhedens Windows-maskine skal bekræfte menuer, adgang og kørsel.

## BBR og DAR i Excel

På arket **bfe-numre** ligger Excel-tabellen `BFE_liste` med overskriften `BFE` i A1 og ét nummer pr. række. Forbindelsesforespørgslen [BFEopslag](BFEopslag.pq) bruger en Web API-nøgle gemt i Excels legitimationsoplysninger til Datafordeleren. Forespørgslen læser hele listen, når `KunFoerste = false`. Tomme celler springes over, og gentagne numre slås op én gang pr. evaluering.

Arket **Bygninger** udvider bygningsrækkerne fra BFEopslag. ID’er bruges til optælling, sammenkobling med DAR og eventuelle særskilte tabeller med egne oplysninger. Hver klientrække identificerer ejendommen med BFE og viser bygningens nummer og adresse.

```powerquery
let
    Fund = Table.SelectRows(BFEopslag, each [Antal] <> null and [Antal] > 0),
    Valg = Table.SelectColumns(Fund, {"BFE", "OpslagstidUTC", "Bygninger"}),
    Felter = {"Bygningsnummer", "Bygningsadresse", "Anvendelseskode", "Kobling", "Adressestatus"}
in
    Table.ExpandTableColumn(Valg, "Bygninger", Felter)
```

### Ejendomme

Åbn den eksisterende forespørgsel **BFEopslag** i Avanceret editor og indsæt [BFEopslag.pq](BFEopslag.pq). Indsæt derefter [Ejendomme.pq](Ejendomme.pq) i den eksisterende forespørgsel **Ejendomme**, og opdatér. Begge skal ændres for at få de nye kolonner i den nuværende tabel. Excel kan bede om Web API-legitimation til EBR på samme måde som til BBR og DAR.

| Kolonne | Hvad klienten får |
| --- | --- |
| BFE | En række pr. BFE, også når ejendommen mangler adresse eller bygninger. |
| Adresse | Ejendommens gældende beliggenhedsadresse. EBR udpeger en DAR-adresse, et DAR-husnummer eller en beliggenhedsbetegnelse. Sidstnævnte vises som angivet i EBR. |
| Anvendelse (BBR) | For samlet fast ejendom og bygning på fremmed grund vises de forskellige anvendelser fra de opførte bygninger, med betegnelserne fra BBR’s kodeliste. For ejerlejligheder bruges anvendelsen af de tilknyttede enheder. En ejendom med flere koder kan derfor få flere betegnelser. En tom celle betyder, at der mangler grundlag for en anvendelse. Klientens egen angivelse af hele ejendommens formål kan føres særskilt pr. BFE. |
| Antal bygninger | Forskellige opførte BBR-bygninger knyttet til dette BFE. En bygning fundet ad flere veje tæller én gang. |
| Antal opførte anlæg | Forskellige tekniske BBR-anlæg med livscyklusstatus 6. Et opført anlæg kan være taget ud af drift. Driftskode 1 betyder i drift. |
| Bemærkning | Tom ved et almindeligt resultat. Ved fx mislykket adresseopslag, manglende jordstykkedækning eller uenighed mellem to bygningsopslag vises årsagen her. Et fuldført opslag uden fund giver 0. Et fejlet eller delvist opslag giver tomt antal for den berørte optælling. Mangler en bygnings eller et anlægs livscyklusstatus, er antallet af opførte i den kategori uafklaret. Tom driftskode påvirker ikke antallet. |

BBR angiver bygningens eller enhedens anvendelse. Et BFE uden opførte bygninger kan godt have et teknisk anlæg. Selve optællingen giver ikke grundlag for at angive »ubebygget« eller gætte et formål. [BBR-bygning](https://grunddatamodel.datafordeler.dk/objekttypekatalog/Bygninger%20og%20boliger/Bygning.html) · [BBR-enhed](https://grunddatamodel.datafordeler.dk/objekttypekatalog/Bygninger%20og%20boliger/Enhed.html) · [EBR](https://confluence.kds.dk/pages/viewpage.action?pageId=234782925)

**Kontrol.** I **BFEopslag** kan du stadig se de tekniske statusfelter. »Mindst én relation for BFE mangler status« betyder, at en fundet tidsfiltreret relation har et tomt statusfelt. Hvis samme bygnings-ID'er findes via grund og jordstykke, giver det alene ingen bemærkning på klientarket. »Kun for samlet fast ejendom« betyder, at krydskontrollen kun gælder denne ejendomstype. Ved en reel forskel mellem de to sæt bygnings-ID'er viser klientarket en bemærkning. Antallet stammer da fra de opførte bygninger fundet via BBR-grunden. Sammenhold de berørte BFE-numre med deres BBR-meddelelser.

**Afstemning.** Sammenhold antal forskellige BFE-numre i input med rækker i **Ejendomme**. Summen af **Antal bygninger** kan afstemmes med **Bygninger**. Afstem **Antal opførte anlæg** med rækker i **Tekniske anlæg** filtreret på **BBR-status** 6. Gennemgå først rækker med tomme antal. **Optælling** bruger alle fundne anlægsstatusser og viser også antallet af unikke ID'er på tværs af ejendomme. Kontrolejendommen BFE 2406207 er dokumenteret i [BBR-meddelelsen](../data/bbr/2406207.pdf).

**Stikprøve 16. december 2026 kl. 10.47 CET.** BFE 2406207 gav Ventemøllevej 21, 4293 Dianalund. Alle tre opførte bygninger har kode 233, *Bygning til vandforsyning*. Det ene tekniske anlæg har klasse 1350, *Offentligt rensningsanlæg*, livscyklusstatus 6 og tom driftskode. Det tæller derfor som ét opført anlæg. Grund og jordstykke gav de samme tre bygnings-ID'er, selv om hjælperelationens status var tom. Stikprøven viser også, hvorfor ejendommens samlede driftsformål kan kræve klientens egen beskrivelse. Registeropslag og M-syntaks er kontrolleret på Mac. En opdatering i Windows-projektmappen efterprøver selve Excel-indlæsningen.

Forespørgslen bruger samme registrerings- og virkningstid i EBR, BBR og DAR. Ejendommens adresse kræver et EBR-opslag og ved en adressereference et DAR-opslag. Bygningernes og anlæggenes egne adresser hentes i detaljearkene. Excel kan evaluere fælles forespørgsler på ny for hvert ark. [Microsoft om gentagne forespørgsler](https://learn.microsoft.com/en-us/power-query/multiple-queries)

**Hvilke anlæg tælles?** Hvert BFE undersøges også ved nul bygninger. Forespørgslen følger direkte relationer via grund og jordstykke for samlet fast ejendom, via ejendomsrelationen for bygning på fremmed grund og ejerlejlighed samt via relevante bygninger og enheder. Ved ejerlejligheder følges egne enheder og direkte tilknyttede bygninger. En enhed i en fælles bygning giver kun belæg for anlæg på den pågældende enhed. Ét anlægs-ID giver én række pr. BFE, også når flere af disse veje finder det. Alle fundne anlægsstatusser vises for det valgte tidspunkt. BBR-status 6 betyder opført. Driftskode 1 betyder i drift og 2 betyder ikke i drift. Øvrige livscyklusstatusser, eksempelvis historisk, tæller med i **AntalAnlaeg**, og kan filtreres i anlægsarket. Afgrænsningen til gældende grunde og opførte bygninger gælder også de afledte søgeveje. Tekniske anlæg uden dokumenteret relation til de undersøgte poster og objekter, som mangler i BBR, kan ikke afklares af udtrækket. I reviewet blev anlægssøgningen udvidet til enheder og bygninger, der alene findes via jordstykke, og ufuldstændig jordstykkedækning fik sin egen status. Koder og felter kontrolleret 16. december 2026 kl. 09.35 CET. [BBR-skema](https://datafordeler.dk/GraphQLSchema/BBR.graphql) · [Klassifikation](https://teknik.bbr.dk/kodelister/0/1/0/Klassifikation) · [Driftsstatus](https://teknik.bbr.dk/kodelister/0/1/0/Driftstatus)

**Afgrænsning.** Listeopslaget bruger opdateringstidspunktet i UTC som både registreringstid og virkningstid. Det følger alle svarsider og gældende BBR-ejendomsrelationer (status 7). For samlet fast ejendom følger det gældende grunde til opførte bygninger (status 6). For bygninger på fremmed grund følger det bygningsrelationen. For ejerlejligheder følger det både direkte bygningsrelationer og bygninger, der rummer en tilknyttet enhed med status 6 eller 7. Ved en tidsmæssigt gældende hjælperelation uden livscyklusstatus vises et forbehold i kolonnen **Kobling**. En relation via grunden eller enheden beskriver en fysisk tilknytning. Ejerskab kræver særskilt belæg. Adressekolonnen bruger bygningens husnummer-ID og DAR’s gældende adressetekst (status 3).

**Kontrolgrundlag.** Felter, filtre og sidemarkører er kontrolleret mod de publicerede [BBR-](https://datafordeler.dk/GraphQLSchema/BBR.graphql) og [DAR-skemaer](https://datafordeler.dk/GraphQLSchema/DAR.graphql). Det uafhængige review pegede på, at ét BFE kan have flere BBR-ejendomsrelationer, og at den samme bygning kan nås ad to veje. Koden behandler alle relationer og samler sammenfaldende bygninger pr. BFE og bygnings-ID. Se [BBR’s ejendomstyper](https://teknik.bbr.dk/kodelister/0/1/0/Ejendomstype), [BBR’s livscyklus](https://teknik.bbr.dk/kodelister/0/1/0/Livscyklus) og [DAR’s statuskoder](https://danmarksadresser.dk/adressedata/kodelister/livscyklus/). Opslag 14. december 2026 kl. 11.37 CET. De tidligere forbindelsesprøver for BBR og DAR er afprøvet i Excel. Brugeren har afstemt 148 bygningsrækker med summen i Ejendomme. Brugeren har den 16. december 2026 meldt 119 tekniske anlæg og bekræftet stikprøven for BFE 2406207. Det er uafklaret, om de 119 er rækker eller unikke ID’er, og om der er uafklarede BFE-numre.

### Hvilke BBR-kategorier dækker arkene?

BBR beskriver fire hovedniveauer. **Grund** bruges til at finde objekter på ejendommen. **Bygning** og **Teknisk anlæg** har hver et detaljeark. **Enhed** er en bolig eller et erhvervslokale og bruges ved sammenkobling. Et selvstændigt overblik over erhvervsenheder og deres adresser kræver et enhedsudtræk. En ubebygget ejendom skal stadig stå i **Ejendomme**. Opgang, etage og fordelingsareal beskriver dele af bygningerne. De øvrige entiteter i GraphQL beskriver bl.a. sager, relationer og fordeling. Gennemgangen fandt ingen yderligere BBR-kategori af selvstændige bygninger eller tekniske anlæg. [BBR’s registreringsniveauer](https://bbr.dk/bbr-oplysninger-i-bbr) · [Datafordelerens BBR-skema](https://datafordeler.dk/GraphQLSchema/BBR.graphql)

Alle 42 officielle klassifikationskoder for tekniske anlæg fandtes i kodetabellen i `BFEopslag.pq` ved kontrollen den 16. december 2026. Kontrollen sammenlignede kodetallene med BBR’s liste. Feltet **Klassifikation** bruges til navngivning, og udtrækket beholder også poster med ukendt eller manglende kode. En forsyningslokalitet kan desuden rumme opførte bygninger, fx kode 233 (vandforsyning) og 234 (håndtering af affald og spildevand). Én lokalitet kan derfor give flere rækker i de to ark. [Klassifikation af tekniske anlæg](https://teknik.bbr.dk/kodelister/0/1/0/Klassifikation) · [Bygningens anvendelse](https://teknik.bbr.dk/kodelister/0/1/0/BygAnvendelse)

Det uafhængige review fremhævede enheder med egne adresser og forskellen mellem et BBR-objekt og et driftsanlæg. Boringer og vandindvindingsanlæg kan undersøges i Jupiter, og regnbetingede udløb i PULS. Der kan være overlap med BBR. Denne kategorikontrol omfatter BBR-modellen og Excel-koden. Hverken driftssteder uden for BFE-listen eller alle objekter på de enkelte ejendomme er efterprøvet. [GEUS om Jupiter](https://www.geus.dk/produkter-ydelser-og-faciliteter/data-og-kort/national-boringsdatabase-jupiter/adgang-til-data/) · [Miljøportalen om regnbetingede udløb](https://support.miljoeportal.dk/hc/da/articles/34025283565597-PULS-Regnbetingede-udl%C3%B8b-Hvordan-finder-man-RBU-data-p%C3%A5-Arealdata)

### Tekniske anlæg

Opret en **tom forespørgsel** med navnet **Tekniske anlæg**. Indsæt koden i **Avanceret editor**, og vælg **Luk og indlæs til… → Tabel → Nyt regneark**.

```powerquery
let
    Fund = Table.SelectRows(BFEopslag, each [TekniskeAnlaeg] <> null and not Table.IsEmpty([TekniskeAnlaeg])),
    Valg = Table.SelectColumns(Fund, {"BFE", "OpslagstidUTC", "TekniskeAnlaeg"}),
    Felter = {"Anlaegsnummer", "Anlægstype", "Klassifikation", "Anlaegsadresse", "BBRstatus", "Driftskode", "Kobling", "Adressestatus"},
    Navne = {"Anlægsnummer", "Anlægstype", "Klassifikation", "Anlægsadresse", "BBR-status", "Driftskode", "Kobling", "Adressestatus"}
in
    Table.ExpandTableColumn(Valg, "TekniskeAnlaeg", Felter, Navne)
```

### Optælling

Opret en **tom forespørgsel** med navnet **Optælling**. Indsæt koden i **Avanceret editor**, og indlæs den som tabel i et nyt regneark.

```powerquery
let
    Kilde = Table.Buffer(Table.SelectColumns(BFEopslag, {"Bygninger", "TekniskeAnlaeg", "Antal", "AntalAnlaeg"})),
    Optæl = (kategori as text, kolonne as text, id as text, antal as text) as record =>
        let
            Tabeller = List.RemoveNulls(Table.Column(Kilde, kolonne)),
            Ider = List.Buffer(List.Combine(List.Transform(Tabeller, each Table.Column(_, id))))
        in
            [Kategori = kategori, Rækker = List.Count(Ider), Unikke = List.Count(List.Distinct(Ider)),
             UafklaredeBFE = Table.RowCount(Kilde) - List.NonNullCount(Table.Column(Kilde, antal))]
in
    Table.FromRecords({Optæl("Opførte bygninger", "Bygninger", "BygningsID", "Antal"),
                       Optæl("Tekniske anlæg, alle fundne statusser", "TekniskeAnlaeg", "AnlaegsID", "AntalAnlaeg")})
```

### Kontrollér resultatet

- Filtrér **Bygninger** og **Tekniske anlæg** på BFE **2406207**. Kontrollér, at du ser bygning **1, 2 og 3** samt teknisk anlæg **1**, klasse **1350 – Offentligt rensningsanlæg**.
- Åbn **Optælling**. Sammenhold **Rækker** for bygninger med de **148** fra sidste kørsel. Aflæs **Unikke** for både bygninger og anlæg. Hvis **UafklaredeBFE** er større end nul, så gennemgå **Bemærkning** i **Ejendomme** og de bagvedliggende statusfelter i **BFEopslag**, før du bruger tallene som totaler.
