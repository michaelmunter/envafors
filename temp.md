# Bygningsadresser til Excel

- [BBR GraphQL på Datafordeleren](https://datafordeler.dk/dataoversigt/bygnings-og-boligregistret-bbr/bbr-graphql/) beskriver adgangen til BBR-data.
- [Datafordelerens eksempel på kobling af BBR og DAR](https://confluence.kds.dk/pages/viewpage.action?pageId=193921225) viser, hvordan man finder en bygnings husnummer i Danmarks Adresseregister. Vejledningen blev opdateret den 21. maj 2026.

Links kontrolleret 11. december 2026 kl. 11.05 CET (UTC+01).

## Test forbindelsen til BBR i Excel

1. Vælg **Data → Hent data → Fra andre kilder → Tom forespørgsel**.
2. Åbn **Avanceret editor**, erstat indholdet med koden nedenfor, og vælg **Udført**.
3. Når Excel spørger om adgang, vælg **Web API**, indtast din egen API-nøgle i loginvinduet, og vælg **Opret forbindelse**.

```powerquery
let
    Svar = Web.Contents(
        "https://graphql.datafordeler.dk/BBR/v3/schema",
        [ApiKeyName = "apiKey"]
    ),
    Skema = Text.FromBinary(Svar, TextEncoding.Utf8)
in
    if Text.Contains(Skema, "BBR_Bygning")
    then "OK – Excel har adgang til BBR"
    else "Der kom et svar, men Excel kunne ikke genkende BBR-skemaet"
```

Hvis Excel viser **OK – Excel har adgang til BBR**, har forespørgslen hentet BBR’s feltoversigt og fundet `BBR_Bygning`. Selve adresseopslaget kræver en separat forespørgsel med et BFE-nummer.
