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

På klientarket **Ejendomme** (oprindeligt **bfe-numre**) ligger den almindelige Excel-tabel `BFE_liste` med kolonnerne `BFE` og `CVR` og én række pr. ejendom. Forbindelsesforespørgslen [BFEopslag](BFEopslag.pq) bruger en Web API-nøgle gemt i Excels legitimationsoplysninger til Datafordeleren. Forespørgslen læser hele listen, når `KunFoerste = false`. Tomme celler springes over, og gentagne numre slås op én gang pr. evaluering.

Indsæt [Bygninger.pq](Bygninger.pq) i forespørgslen **Bygninger**. Arket viser bygningernes nummer, adresse, anvendelseskode, **BBR-status** og bygnings-ID. Du kan selv filtrere på fx **3 - Under opførelse** eller **6 - Opført**. Alle fundne statustyper vises i både **Bygninger** og **Tekniske anlæg**, også **10 - Historisk** og **11 - Fejlregistreret**. En tom status får en særskilt tekst, og en ukendt kode vises med den værdi, registret leverede. En ejendom med nul opførte objekter kan derfor godt have detaljerækker.

### Ejendomme

Klienten vedligeholder én række pr. BFE i den almindelige tabel `BFE_liste` på **Ejendomme**. Forespørgslen **BFEopslag** slår BFE op og tager CVR fra samme række i Excel. Forespørgslen **Ejendomme** leverer registerdata til `BBR_Ejendomme` på **Registerdata**. På **Ejendomme** finder GPS-formlen BFE-nummerets placering med XSAMMENLIGN og læser den tilsvarende celle i `BBR_Ejendomme[GPS]` med INDEKS. Tomme GPS-felter og ejendomme, der afventer opslag, vises som tomme i denne kolonne. I de to optællinger vises et registreret nul som 0. Manuelle oplysninger gemmes i egne kolonner i samme tabel. En opdatering af forespørgslen **Ejendomme** er nok til ejendomsarket. **Opdater alle** opdaterer også detaljearkene og optællingen.

Åbn den eksisterende forespørgsel **BFEopslag** i Avanceret editor og indsæt [BFEopslag.pq](BFEopslag.pq). Indsæt derefter [Ejendomme.pq](Ejendomme.pq) i den eksisterende forespørgsel **Ejendomme**, og opdatér. Begge skal ændres for at få de nye kolonner i den nuværende tabel. Excel kan bede om Web API-legitimation til EBR på samme måde som til BBR og DAR.

| Kolonne | Hvad klienten får |
| --- | --- |
| BFE | En række pr. BFE, også når ejendommen mangler adresse eller bygninger. |
| CVR | Fra `BFE_liste[CVR]`. Vises som tekst efter BFE i **Registerdata**, **Bygninger** og **Tekniske anlæg**. Ved flere forskellige CVR for samme BFE samles de med komma i én celle. Ved tomt CVR eller en ældre liste uden CVR-kolonne er feltet tomt. |
| Adresse | Ejendommens gældende beliggenhedsadresse. EBR udpeger en DAR-adresse, et DAR-husnummer eller en beliggenhedsbetegnelse. Sidstnævnte vises som angivet i EBR. |
| GPS | Ét koordinatpar pr. linje for ejendommens jordstykker, også ved en officiel adresse. Udpeger EBR en bestemt matrikel, vises punktet for den. |
| Anvendelse (BBR) | For samlet fast ejendom og bygning på fremmed grund vises de forskellige anvendelser fra de opførte bygninger, med betegnelserne fra BBR’s kodeliste. For ejerlejligheder bruges anvendelsen af tilknyttede enheder med status 6 eller 7. En ejendom med flere koder kan derfor få flere betegnelser. En tom celle betyder, at der mangler grundlag for en anvendelse. Klientens egen angivelse af hele ejendommens formål kan føres særskilt pr. BFE. |
| Antal opførte bygninger | Forskellige opførte BBR-bygninger knyttet til dette BFE. En bygning fundet ad flere veje tæller én gang. |
| Antal opførte anlæg | Forskellige tekniske BBR-anlæg med livscyklusstatus 6. Et opført anlæg kan være taget ud af drift. Driftskode 1 betyder i drift. |
| Bemærkning | Tom ved et almindeligt resultat. Ved fx mislykket adresseopslag, manglende jordstykkedækning eller uenighed mellem to bygningsopslag vises årsagen her. Et fuldført opslag uden fund giver 0. Et fejlet eller delvist opslag giver tomt antal for den berørte optælling. Mangler en bygnings eller et anlægs livscyklusstatus, eller er koden ukendt, er antallet af opførte i den kategori uafklaret. Tom driftskode påvirker ikke antallet. |

BBR angiver bygningens eller enhedens anvendelse. Et BFE uden opførte bygninger kan godt have et teknisk anlæg. Selve optællingen giver ikke grundlag for at angive »ubebygget« eller gætte et formål. [BBR-bygning](https://grunddatamodel.datafordeler.dk/objekttypekatalog/Bygninger%20og%20boliger/Bygning.html) · [BBR-enhed](https://grunddatamodel.datafordeler.dk/objekttypekatalog/Bygninger%20og%20boliger/Enhed.html) · [EBR](https://confluence.kds.dk/pages/viewpage.action?pageId=234782925)

**Kontrol.** I **BFEopslag** kan du stadig se de tekniske statusfelter. »Mindst én relation for BFE mangler status« betyder, at en fundet tidsfiltreret relation har et tomt statusfelt. Hvis samme bygnings-ID'er findes via grund og jordstykke, giver det alene ingen bemærkning på klientarket. »Kun for samlet fast ejendom« betyder, at krydskontrollen kun gælder denne ejendomstype. Ved en forskel mellem de to sæt bygnings-ID’er viser **Ejendomme** en bemærkning. Fund fra begge veje bevares. Hvis uenigheden vedrører opførte bygninger, står bygningstotalen tom. En forskel, som alene vedrører øvrige statusser, fremgår som en bemærkning. I **Bygninger** viser **Kobling**, om bygningen blev fundet via grund, jordstykke eller begge veje. Sammenhold de berørte BFE-numre med deres BBR-meddelelser.

Når en sagsgrund (status 4) mangler en egen jordstykkereference, slår forespørgslen den op i `BBR_Sagsniveau` via `sagsdataGrund`. Aktuelle sagsniveauer skal have status 5 og entydigt pege via `stamdataGrund` på en gældende grund med samme ejendomsrelations-ID og en kendt jordstykkereference. Først da kan den forbindelse bruges i dækningskontrollen. Der søges fortsat på begge grunde. Ved uafklarede relationer eller opslagsfejl står den berørte optælling tom. Gennemgangen af de tre ejendomme den 18. december 2026 bekræftede forbindelsen i OIS via sagsgrundens `Byggesag.sagsdataId`, `stamdataId` og `sagsniveauStatus`. Det uafhængige review bekræftede samme ID-par i alle tre tilfælde. Se [kildeindeks S572, S574 og S576](../research/sources.csv) og [BBR-skema](https://datafordeler.dk/GraphQLSchema/BBR.graphql).

**Afstemning.** Sammenhold antal forskellige BFE-numre i input med rækker i **Ejendomme**. Filtrér både **Bygninger** og **Tekniske anlæg** på **6 - Opført**. Tæl forskellige bygnings- og anlægs-ID’er pr. BFE, og sammenhold tallene med **Antal opførte bygninger** og **Antal opførte anlæg**. Ved uafklarede totaler kan der stadig være detaljerækker. Læs årsagen i **Bemærkning**. **Optælling** viser også antallet af unikke opførte ID’er på tværs af ejendomme. Kontrolejendommen BFE 2406207 er dokumenteret i [BBR-meddelelsen](../data/bbr/2406207.pdf).

**Stikprøve 16. december 2026 kl. 10.47 CET.** BFE 2406207 gav Ventemøllevej 21, 4293 Dianalund. Ved den bredere kontrol kl. 12.14 havde ejendommen fire bygningsrækker, hvoraf én havde status 10. Alle tre opførte bygninger har kode 233, *Bygning til vandforsyning*. Det ene tekniske anlæg har klasse 1350, *Offentligt rensningsanlæg*, livscyklusstatus 6 og tom driftskode. Det tæller derfor som ét opført anlæg. Grund og jordstykke gav de samme bygnings-ID’er, selv om hjælperelationens status var tom. Stikprøven viser også, hvorfor ejendommens samlede driftsformål kan kræve klientens egen beskrivelse. Registeropslag og M-syntaks er kontrolleret på Mac. En opdatering i Windows-projektmappen efterprøver selve Excel-indlæsningen.

Forespørgslen bruger samme registrerings- og virkningstid i EBR, BBR og DAR. Ejendommens adresse kræver et EBR-opslag og ved en adressereference et DAR-opslag. Bygningernes og anlæggenes egne adresser hentes i detaljearkene. Excel kan evaluere fælles forespørgsler på ny for hvert ark. [Microsoft om gentagne forespørgsler](https://learn.microsoft.com/en-us/power-query/multiple-queries)

**Hvilke anlæg vises?** Hvert BFE undersøges også ved nul bygninger. Forespørgslen følger direkte relationer via grund og jordstykke for samlet fast ejendom, via ejendomsrelationen for bygning på fremmed grund og ejerlejlighed samt via relevante bygninger og enheder. Ved ejerlejligheder følges egne enheder og direkte tilknyttede bygninger. En enhed i en fælles bygning giver kun belæg for anlæg på den pågældende enhed. Ved samlet fast ejendom undersøges også sagsgrunde (4) og foreløbige grunde (19). Samme registrering fundet ad flere veje samles pr. BFE og objekt-ID. De fundne veje fremgår af **Kobling**. Hvis samme ID har modstridende værdier, vises varianterne, og ejendommen får en bemærkning. Hvert ID tæller højst én gang pr. BFE i en opgjort total. Ved en fejl eller ufuldstændig dækning skal de berørte opslag gennemgås. [BBR-skema](https://datafordeler.dk/GraphQLSchema/BBR.graphql) · [Klassifikation](https://teknik.bbr.dk/kodelister/0/1/0/Klassifikation)

**Afgrænsning.** Listeopslaget bruger opdateringstidspunktet i UTC som både registreringstid og virkningstid. Det følger alle svarsider og de gældende BBR-ejendomsrelationer (status 7). Detaljearkene kan derfor vise objekter, der står som historiske i dagens register, hvis de kan knyttes til den undersøgte ejendom. Tidligere registerversioner og ophørte ejendomstilknytninger kræver et opslag på et tidligere tidspunkt. Ved en tidsmæssigt gældende hjælperelation uden livscyklusstatus vises et forbehold i kolonnen **Kobling**. En relation via grunden eller enheden beskriver en fysisk tilknytning. Ejerskab kræver særskilt belæg. Adressekolonnen bruger objektets husnummer-ID og DAR’s gældende adressetekst (status 3).

**Kontrolgrundlag.** Felter, filtre og sidemarkører er kontrolleret mod de publicerede [BBR-](https://datafordeler.dk/GraphQLSchema/BBR.graphql) og [DAR-skemaer](https://datafordeler.dk/GraphQLSchema/DAR.graphql). Det uafhængige review pegede på, at ét BFE kan have flere BBR-ejendomsrelationer, og at den samme bygning kan nås ad to veje. Koden behandler alle relationer og samler sammenfaldende bygninger pr. BFE og bygnings-ID. Se [BBR’s ejendomstyper](https://teknik.bbr.dk/kodelister/0/1/0/Ejendomstype), [BBR’s livscyklus](https://teknik.bbr.dk/kodelister/0/1/0/Livscyklus) og [DAR’s statuskoder](https://danmarksadresser.dk/adressedata/kodelister/livscyklus/). Opslag 14. december 2026 kl. 11.37 CET. De tidligere forbindelsesprøver for BBR og DAR er afprøvet i Excel. Brugeren har afstemt 148 bygningsrækker med summen i Ejendomme. Brugeren har den 16. december 2026 meldt 119 tekniske anlæg og bekræftet stikprøven for BFE 2406207. Det er uafklaret, om de 119 er rækker eller unikke ID’er, og om der er uafklarede BFE-numre.

### Vedligeholdelse på ejendommen i DocuNote Finder

Brug det bekræftede BFE-nummer til at samle oplysningerne fra driftslisterne på **én ejendom**. Feltoversigten placerer **Vintervedligeholdelse** og **Grøn vedligeholdelse** på ejendommens rod med visning i tabellen. Begge felter følger ejendommen, også når der er flere bygninger og tekniske anlæg på adressen. [Feltoversigt](../outputs/ejendomsarkiv-review/data-felter.md)

En ejendom kan have flere adresser og adskilte jordstykker, mens EBR viser én beliggenhedsadresse. Behold derfor arbejdsadressen eller stednavnet fra bilaget, også når det afviger fra adressen på **Ejendomme**. Beskriv afgrænsningen pr. ydelse. Brug matrikelnummer med ejerlav, en bygning, et anlæg eller et kortbilag, når det præciserer stedet. Markér kun en hel ejendom eller et helt jordstykke som omfattet, hvis det fremgår af grundlaget. Ved arbejde på andres jord kræver en eventuel økonomisk tilknytning til et andet BFE sit eget belæg. [Geodatastyrelsen om ejendommens beliggenhedsadresse](https://gst.dk/ny-mat/ejerfortegnelsen-og-ejendomsbeliggenhedsregistret/ejendomsbeliggenhedsregistret)

Ved sammenkørslen i Excel bevares hver kilderække med ydelse, den oprindelige områdebeskrivelse og kildehenvisning. Saml bekræftede rækker pr. BFE i de to felter, og bevar hvert område sammen med sin ydelse. Eksempelvis kan samme ejendom have *Snerydning af indkørsel* og *Græsslåning langs hegnet*. Hvis kilden kun angiver ejendommen, skriv fx *Snerydning – område ikke angivet*. Lad en manglende listepost stå som *Uafklaret*. Brug kun *Nej*, når fravalget er dokumenteret. Behold rækker med uafklaret BFE i Excel til afklaring. Hvis et område strækker sig over flere ejendomme, medtages den dokumenterede del på hver berørt BFE.

Ved overdragelse samles godkendte oplysninger fra bilagene én gang pr. BFE. Kopiér de færdigberegnede vedligeholdelsesfelter og indsæt dem som værdier på klientarket. Kontrollér en kopi efter fjernelse af den midlertidige samkørsel. Vintervedligeholdelse og grøn vedligeholdelse er derefter almindelige redigerbare felter på ejendommen.

#### Formler til vedligeholdelse

Brug disse formler under engangssamkørslen. Eksemplerne bruger tabellen `DriftMatch` og kolonnerne **Valgt BFE**, **Kategori** (Sne eller Grøn) og **Beskrivelse** (ydelse og område). Rækkens **BFE** bruges til at hente alle bekræftede match. Tilpas tabel- og kolonnenavne til arbejdsbogen.

**Vintervedligeholdelse**

```excel
=HVIS([@BFE]="";"";TEKST.KOMBINER(TEGN(10);SAND;FILTRER(HVIS(DriftMatch[Beskrivelse]="";"Beskrivelse mangler";DriftMatch[Beskrivelse]);((DriftMatch[Valgt BFE]&"")=([@BFE]&""))*(DriftMatch[Kategori]="Sne");"Uafklaret")))
```

**Grøn vedligeholdelse**

```excel
=HVIS([@BFE]="";"";TEKST.KOMBINER(TEGN(10);SAND;FILTRER(HVIS(DriftMatch[Beskrivelse]="";"Beskrivelse mangler";DriftMatch[Beskrivelse]);((DriftMatch[Valgt BFE]&"")=([@BFE]&""))*(DriftMatch[Kategori]="Grøn");"Uafklaret")))
```

### Hvilke BBR-kategorier dækker arkene?

BBR beskriver fire hovedniveauer. **Grund** bruges til at finde objekter på ejendommen. **Bygning** og **Teknisk anlæg** har hver et detaljeark. **Enhed** er en bolig eller et erhvervslokale og bruges ved sammenkobling. Et selvstændigt overblik over erhvervsenheder og deres adresser kræver et enhedsudtræk. En ubebygget ejendom skal stadig stå i **Ejendomme**. Opgang, etage og fordelingsareal beskriver dele af bygningerne. De øvrige entiteter i GraphQL beskriver bl.a. sager, relationer og fordeling. Gennemgangen fandt ingen yderligere BBR-kategori af selvstændige bygninger eller tekniske anlæg. [BBR’s registreringsniveauer](https://bbr.dk/bbr-oplysninger-i-bbr) · [Datafordelerens BBR-skema](https://datafordeler.dk/GraphQLSchema/BBR.graphql)

Alle 42 officielle klassifikationskoder for tekniske anlæg fandtes i kodetabellen i `BFEopslag.pq` ved kontrollen den 16. december 2026. Kontrollen sammenlignede kodetallene med BBR’s liste. Feltet **Klassifikation** bruges til navngivning, og udtrækket beholder også poster med ukendt eller manglende kode. En forsyningslokalitet kan desuden rumme opførte bygninger, fx kode 233 (vandforsyning) og 234 (håndtering af affald og spildevand). Én lokalitet kan derfor give flere rækker i de to ark. [Klassifikation af tekniske anlæg](https://teknik.bbr.dk/kodelister/0/1/0/Klassifikation) · [Bygningens anvendelse](https://teknik.bbr.dk/kodelister/0/1/0/BygAnvendelse)

Det uafhængige review fremhævede enheder med egne adresser og forskellen mellem et BBR-objekt og et driftsanlæg. Boringer og vandindvindingsanlæg kan undersøges i Jupiter, og regnbetingede udløb i PULS. Der kan være overlap med BBR. Denne kategorikontrol omfatter BBR-modellen og Excel-koden. Hverken driftssteder uden for BFE-listen eller alle objekter på de enkelte ejendomme er efterprøvet. [GEUS om Jupiter](https://www.geus.dk/produkter-ydelser-og-faciliteter/data-og-kort/national-boringsdatabase-jupiter/adgang-til-data/) · [Miljøportalen om regnbetingede udløb](https://support.miljoeportal.dk/hc/da/articles/34025283565597-PULS-Regnbetingede-udl%C3%B8b-Hvordan-finder-man-RBU-data-p%C3%A5-Arealdata)

### GPS for alle ejendomme

**BFEopslag** søger efter jordstykker for hvert gyldigt BFE i tabellen `BFE_liste`, også når ejendommen har en officiel adresse. GPS er et punkt inde på jordstykket. En indkørsel, bygning eller et anlæg kan ligge et andet sted. Flere jordstykker vises i rækkefølge efter jordstykke-ID, med et linjeskift mellem hvert koordinatpar. Hver linje består af breddegrad og længdegrad i WGS84 med decimalpunktum og komma mellem tallene. [Vejdirektoratets matrikellag](https://kort.vd.dk/server/rest/services/Grunddata/Matriklen_gaeldende/MapServer/20) · [Esris beskrivelse af punktberegningen](https://developers.arcgis.com/rest/services-reference/enterprise/label-points/)

Hvis EBR udpeger en bestemt matrikel efter `matr.nr.`, vises kun punktet for det pågældende nummer og ejerlav, også ved tilføjelsen `, m.fl.`. Hvis et vellykket kortopslag giver nul jordstykker direkte på BFE, kan en bygning på fremmed grund eller en ejerlejlighed få punkter for den jord, dens opførte bygninger ligger på. Her bruges BBR’s relation mellem ejendommen, bygningen og jordstykke-ID’et. Et punkt på en anden ejendoms jord beskriver kun beliggenheden. Hvis tilknytningen er uafklaret, står GPS tom, og årsagen fremgår af **Bemærkning** på **Registerdata**.

**Registerdata** indeholder den færdige GPS-tekst. Brug denne formel i GPS-kolonnen i tabellen `BFE_liste` på **Ejendomme**. Den finder rækken én gang med et eksakt match på BFE-nummeret og læser derefter GPS-cellen direkte. En tom kildecelle eller et manglende match giver et tomt GPS-felt. En fejl i den fundne GPS-celle vises, så den kan undersøges. [Microsoft om XSAMMENLIGN](https://support.microsoft.com/da-dk/excel/functions/xmatch-function) · [Microsoft om INDEKS](https://support.microsoft.com/da-dk/excel/functions/index-function)

```excel
=LET(pos;HVISIT(XSAMMENLIGN(FJERN.OVERFLØDIGE.BLANKE(BFE_liste[@BFE]&"");BBR_Ejendomme[BFE];0);0);HVIS(pos=0;"";HVIS(ER.TOM(INDEKS(BBR_Ejendomme[GPS];pos));"";INDEKS(BBR_Ejendomme[GPS];pos))))
```

Formlen er afprøvet i LibreOffice Calc med 254 syntetiske koordinatpar og 253 linjeskift. I Windows-arbejdsbogen kan du bruge `EKSAKT` på de to GPS-celler for samme BFE. `SAND` betyder, at hele teksten inklusive linjeskift er ens. Slå **Ombryd tekst** til i GPS-kolonnerne. På **Registerdata** kan du markere ét koordinatpar i formellinjen, kopiere det og sætte det ind i Google Maps. Hvis en ejendom har over 254 punkter, forklarer **Bemærkning**, at listen overskrider Excels grænse for linjeskift i én celle. [Microsoft om Excels grænser](https://support.microsoft.com/en-us/excel/excel-specifications-and-limits)

På en pc uden login kan [Map Plotter](https://iotools.cloud/tool/map-plotter/) vise alle punkter fra én GPS-celle. Markér teksten i formellinjen på **Registerdata**, og indsæt den i **Points — one per line**, med breddegrad først. Siden beskriver, at den tegner en markør for hvert talpar. [Googles almindelige Maps-søgning](https://developers.google.com/maps/documentation/urls/get-started#search-action) viser én nål ved søgning på koordinater.

Alle punkter fra én GPS-celle kan vises samtidigt i [Google My Maps](https://www.google.com/maps/d/). Hent [GPS.csv](GPS.csv), og åbn den i Notesblok. Kopiér hele teksten fra GPS-cellens formellinje på **Registerdata**, og indsæt den under overskriften `Latitude,Longitude`. Gem filen og importér den i et kortlag. Hver datarække giver en markør. Ved import sendes de to koordinatkolonner til Google. Næste ejendoms koordinater kan erstatte de tidligere via lagets menu for genimport. [Google om kortimport](https://support.google.com/mymaps/answer/3024836?hl=da)

For hver gruppe på op til 50 forskellige BFE-numre henter forespørgslen matrikelflader i sider på 50 og sender op til 50 flader ad gangen til punktberegning. Hvert punkt matches tilbage til BFE via jordstykkets registeroplysninger. Forespørgslen kontrollerer jordstykke-ID, sidegrænser, koordinatsystem og antal punkter. Ved fejl i en gruppe prøver den de berørte BFE enkeltvis. Hvis enkeltopslaget også fejler, vises fejlen i **Bemærkning**. [Esris beskrivelse af forespørgsler til kortlaget](https://developers.arcgis.com/rest/services-reference/enterprise/query-feature-service-layer/)

**Tidsmåling 23. december 2026.** De første 10 forskellige BFE i kortlaget sorteret efter ObjectID gav 12 punkter, heraf to BFE med to linjer. Koordinatteksten for hvert BFE var identisk ved enkeltvise og samlede opslag. I to forsøg pr. metode faldt antallet af kortkald fra 20 til 2 og tiden fra 16,6–18,8 til 2,5–3,0 sekunder. De første 50 forskellige BFE gav 55 punkter fordelt på to resultatsider og to punktberegninger på i alt 7,2 sekunder. Målingerne omfatter kortkald fra udviklingsmiljøet. Den samlede opdateringstid i Excel afhænger også af antallet og størrelsen af jordstykkerne, øvrige registeropslag og forbindelsen. Se kildeindeks S601–S603.

Kontrol 23. december 2026. BFE 10104172 gav tre forskellige jordstykker og BFE 2531351 gav ét. OIS viste de samme jordstykke-ID’er. Hvert afrundet kortpunkt gav træf inde i det tilsvarende jordstykke ved et rumligt modopslag. For BFE 10104172 gav en test med to resultater pr. side samme ID’er og punktplaceringer som én samlet side. Det uafhængige review bekræftede, at postbyen alene ikke identificerer et jordstykke, og at et andet BFE på jorden under en bygning kræver en særskilt relation. Se kildeindeks S595–S600. [Matriklen for BFE 10104172](https://www.matriklen.dk/kort/sfe/10104172)

Kontrol 21. december 2026 kl. 13.25 CET. BFE 100848733 gav punktet `55.4065487,11.3297346` på matrikel 8hc, Holmstrup, Slagelse Jorder. For BFE 100896237, hvor EBR-betegnelsen slutter på »15c Vemb By, Vemb, m.fl.«, gav opslaget ét punkt på den nævnte matrikel. Begge punkter blev slået tilbage op i matrikellaget og lå i det forventede jordstykke. Se kildeindeks S587–S594. [Matrikelkort for 8hc](https://www.matriklen.dk/kort/jordstykke/100831433) · [Matrikelkort for 15c](https://www.matriklen.dk/kort/jordstykke/2261270)

### Tekniske anlæg

Indsæt [TekniskeAnlaeg.pq](TekniskeAnlaeg.pq) i **Avanceret editor** i forespørgslen **Tekniske anlæg**. Første gang kan forespørgslen oprettes som en tom forespørgsel og indlæses som en tabel. Hvert anlæg har to særskilte kolonner. **BBR-status** er anlæggets registrerede livscyklus. **Driftsstatus** viser fx **1 - I drift** eller **2 - Ikke i drift**. Begge kan bruges som filtre. Et anlæg med status 6 og uoplyst driftsstatus tæller som opført. [BBR’s livscyklus](https://teknik.bbr.dk/kodelister/0/1/0/Livscyklus) · [Driftsstatus](https://teknik.bbr.dk/kodelister/0/1/0/Driftstatus)

### Optælling

Indsæt [Optaelling.pq](Optaelling.pq) i **Avanceret editor** i forespørgslen **Optælling**. Første gang kan den oprettes som en tom forespørgsel og indlæses som en tabel. Rækkerne for opførte bygninger og opførte anlæg tæller ID’er med status 6. **UafklaredeBFE** viser, hvor mange ejendomme der mangler en sikker total i den pågældende kategori.

### Kontrollér resultatet

- Filtrér **Bygninger** og **Tekniske anlæg** på BFE **2406207**. Der er fire bygningsrækker. Vælg **6 - Opført** for at se bygning **1, 2 og 3**, eller **10 - Historisk** for at se den fjerde række. Teknisk anlæg **1** har klasse **1350 – Offentligt rensningsanlæg** og uoplyst driftsstatus.
- På BFE **5367105** skal **Tekniske anlæg** vise nødstrømsforsyningsanlæg nr. 1 med **3 - Under opførelse** og **1 - I drift**. **Ejendomme** viser tre opførte bygninger og nul opførte anlæg. Den offentlige BBR-visning viser anlægget. I BBR-meddelelsen står anlæg nr. 1 under byggesag 26-011221. Opslag 16. december 2026 kl. 12.09 CET. [BBR på web](https://bbr.dk/se-bbr-oplysninger/0/1/0/bfe:5367105) · [BBR-meddelelsen, side 4](https://bbr.dk/pls/wwwdata/get_newois_pck.show_bbr_meddelelse_pdf?i_bfe=5367105#page=4)
- På BFE **5369370** viser **Ejendomme** to opførte bygninger og to opførte anlæg. I **Tekniske anlæg** ses fem rækker. To har **6 - Opført**, to har **10 - Historisk**, og én har **9 - Afsluttet**. De to opførte anlæg er tanken og skorstenen. [BBR-meddelelsen, side 3–4](https://bbr.dk/pls/wwwdata/get_newois_pck.show_bbr_meddelelse_pdf?i_bfe=5369370#page=3)
- Åbn **Optælling**. Sammenhold **Rækker** for hver kategori med **6 - Opført** i det tilsvarende detaljeark. Aflæs **Unikke** for både bygninger og anlæg. Hvis **UafklaredeBFE** er større end nul, så gennemgå **Bemærkning** i **Ejendomme** og de bagvedliggende statusfelter i **BFEopslag**, før du bruger tallene som totaler.
