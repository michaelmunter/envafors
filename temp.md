# Match snerydning og grønne arealer med ejendomme

## Gør samkørselsarket klar

Brug en almindelig Excel-tabel på samkørselsarket til dine valg. Hvis lokationerne allerede er indsat som værdier, kan du fortsætte i den tabel. Hvis en forespørgsel indlæser lokationerne på arket, så kopiér dem til et nyt ark med **Indsæt speciel → Værdier**, og vælg **Indsæt → Tabel**. Lad forespørgslen opdatere sit oprindelige ark. Kopien viser lokationerne på kopieringstidspunktet. Hvis lokationslisten skal følge hver opdatering automatisk, så behold den som forespørgsel og brug en separat, almindelig koblingstabel, hvor du gemmer kilde, opgave, fast lokations-ID og valgt BFE. Slå de aktuelle lokationsoplysninger op i kildetabellen efter det faste ID.

Behold **Kilde**, **Opgave**, **LokationsID**, **Adresse** og den oprindelige lokationsbeskrivelse. Brug et fast ID fra kilden, hvis der findes et. Hvis du selv tildeler ID’er, så gem dem som værdier. Brug kilden sammen med ID’et, hvis samme nummer forekommer i flere lister. Når du får en ny fil, så afstem mod de eksisterende ID’er og tilføj nye lokationer. En ændret adresse eller beskrivelse på et kendt ID skal gennemgås igen. Hvis kilden mangler stabile ID’er, må nye versioner afstemmes manuelt.

## Tilføj tre kolonner

Formlerne passer til dansk Excel med XOPSLAG og semikolon. Klik i ejendomstabellen, og find **Tabelnavn** under **Tabeldesign**. Erstat `Ejendomme` i formlerne, hvis tabellen hedder noget andet. Den skal have kolonnerne **BFE** og **Adresse**.

**BFE-forslag** · Indsæt denne formel i første datarække. Den viser et forslag, når den fulde kildeadresse passer til præcis én række i ejendomstabellen. Brug vej, husnummer og postnummer/by, når de er oplyst.

```excel
=HVIS([@Adresse]="";"";HVIS(SUMPRODUKT(--(Ejendomme[Adresse]=[@Adresse]))=1;XOPSLAG([@Adresse];Ejendomme[Adresse];Ejendomme[BFE];"";0);""))
```

**Valgt BFE** · Formatér kolonnen som **Tekst**. Når du har bekræftet ejendommen ud fra lokationsbeskrivelsen, kortet eller andet grundlag, så skriv BFE-nummeret her, eller kopiér forslaget med **Indsæt speciel → Værdier**. Et tomt forslag betyder, at adressen mangler, afviger eller findes flere gange. Søg evt. i **Bygninger → Bygningsadresse**. Ved tvivl lader du feltet stå tomt. Dækker ét arbejdsområde dokumenteret flere ejendomme, så brug én række pr. BFE med samme kilde, opgave og lokations-ID.

**Kontrol** · Indsæt denne formel i første datarække. Den viser også, hvis et tidligere valgt nummer forsvinder fra ejendomslisten.

```excel
=HVIS([@[Valgt BFE]]="";"Afventer valg";HVIS(SUMPRODUKT(--(Ejendomme[BFE]=([@[Valgt BFE]]&"")))=1;"BFE findes";"Tjek valgt BFE"))
```

Prøv med én lokation først. Gem et valgt BFE som værdi, vælg **Data → Opdater alle**, og kontrollér, at den samme lokation stadig har det valgte nummer. Sortér altid hele tabellen. Du kan skrive grundlaget for et manuelt valg i en kolonne **Bemærkning** på samme række.
