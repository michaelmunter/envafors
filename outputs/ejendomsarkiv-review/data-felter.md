# Data-felter

*Scope* angiver, om feltet hører til på selskabet eller ejendommen. *Emnemappe* angiver placeringen på det niveau. Eksemplet under MATRIKLEN viser et direkte opslag for en samlet fast ejendom med BFE-nr. 5353374 som sidste led i linket.

Standardmapperne 01–09 er med, også hvor datafeltet står tomt, så klienten kan tage stilling til felterne mappe for mappe. 99 Øvrige er kun med i denne oversigt for at vise, at mappen skal oprettes. Den har ingen standardfelter eller standardsager.

For ejendomshandel foreslås *01 Adkomst* på to niveauer. Køb starter i selskabets 01. Salg af én ejendom starter i ejendommens 01. Ved samlet salg af flere ejendomme kan sælgerselskabets 01 bruges.

| Datafelt | Scope | Emnemappe | Visning | Beskrivelse | Kilde | Håndtering |
|---|---|---|---|---|---|---|
| Selskabsnavn | Selskab | Rod | Tabel |  |  |  |
| CVR-nr | Selskab | Rod | Åbning + Tabel |  | [virk.dk](https://virk.dk) | Hent fra virk |
|  | Selskab | 01 Adkomst |  |  |  |  |
| Kendenavn | Ejendom | Rod | Tabel |  |  |  |
| BFE-nr | Ejendom | Rod | Tabel + Åbning |  |  |  |
| Adresse | Ejendom | Rod | Åbning |  |  |  |
| Anvendelse | Ejendom | Rod | Tabel + Åbning |  |  |  |
| Ejendomsansvarlig | Ejendom | Rod | Detaljer |  |  |  |
| MATRIKLEN | Ejendom | Rod | Link i top |  | [https://www.matriklen.dk/kort/sfe/5353374](https://www.matriklen.dk/kort/sfe/5353374) |  |
| TINGLYSNING | Ejendom | Rod | Link i top |  |  |  |
| PLANDATA | Ejendom | Rod | Link i top |  |  |  |
| BBR | Ejendom | Rod | Link i top |  |  |  |
| Vintervedligeholdelse | Ejendom | Rod | Tabel |  |  |  |
| Grøn vedligeholdelse | Ejendom | Rod | Tabel |  |  |  |
| Er forsikret? (ja/nej) | Ejendom | Rod | Tabel |  |  |  |
| Forsikrings-sum | Ejendom | Rod | Tabel |  |  |  |
|  | Ejendom | 01 Adkomst |  |  |  |  |
|  |  | 02 Servitutter og rettigheder |  |  |  |  |
|  |  | 03 Brugsaftaler |  |  |  |  |
|  |  | 04 Plan- og byggesager |  |  |  |  |
| Jordforurening | Ejendom | 05 Miljø |  |  |  |  |
| Områdeklassificering | Ejendom | 05 Miljø |  |  |  |  |
|  |  | 06 Teknisk dokumentation |  |  |  |  |
|  |  | 07 Drift og vedligehold |  |  |  |  |
|  |  | 08 Forsikring og skader |  |  |  |  |
|  |  | 09 Ejendomsøkonomi |  |  |  |  |
|  |  | 99 Øvrige |  |  |  |  |
