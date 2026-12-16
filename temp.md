# Opdatér arket Ejendomme i Excel

1. Vælg **Data → Forespørgsler og forbindelser**. Åbn den eksisterende **BFEopslag**, vælg **Avanceret editor**, og erstat koden med [BFEopslag.pq](windows/BFEopslag.pq). Behold den som forbindelse.
2. Åbn den eksisterende forespørgsel **Ejendomme** på samme måde. Erstat koden med [Ejendomme.pq](windows/Ejendomme.pq). Behold indlæsningen til det nuværende ark.
3. Vælg **Data → Opdater alle**. Hvis Excel spørger om adgang til Ejendomsbeliggenhedsregistret (EBR), vælg **Web API** og brug samme Datafordeler-nøgle som til BBR og DAR.
4. Filtrér på BFE **2406207**. Kontrollér adressen samt **3 bygninger** og **1 opført anlæg**. Filtrér derefter **Bemærkning** på udfyldte værdier for at se uafklarede opslag på resten af listen.

Arket **Tekniske anlæg** viser fortsat anlæggene enkeltvis med BBR-status og driftskode. **Optælling** medtager også anlæg med andre BBR-statusser end opført. [Felter og optælling](windows/README.md#bbr-og-dar-i-excel)
