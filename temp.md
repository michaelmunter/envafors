# Opdatér ejendoms- og anlægsoversigten i Excel

1. Vælg **Data → Forespørgsler og forbindelser**. Åbn den eksisterende **BFEopslag**, vælg **Avanceret editor**, og erstat koden med [BFEopslag.pq](windows/BFEopslag.pq). Behold den som forbindelse.
2. Åbn **Optælling** på samme måde, og indsæt [Optaelling.pq](windows/Optaelling.pq). Det eksisterende ark **Tekniske anlæg** modtager automatisk de opførte anlægsrækker fra **BFEopslag**.
3. Hvis **Ejendomme** stadig har de gamle kolonner fra før adresseændringen, indsæt også [Ejendomme.pq](windows/Ejendomme.pq) i den forespørgsel. Behold indlæsningen til de nuværende ark.
4. Vælg **Data → Opdater alle**. Hvis Excel spørger om adgang til Ejendomsbeliggenhedsregistret (EBR), vælg **Web API** og brug samme Datafordeler-nøgle som til BBR og DAR.
5. Filtrér på BFE **2406207**. Kontrollér adressen samt **3 bygninger** og **1 opført anlæg**. Filtrér derefter **Bemærkning** på udfyldte værdier for at se uafklarede opslag på resten af listen.

På BFE **5369370** skal **Ejendomme**, **Bygninger** og **Tekniske anlæg** stemme overens: to bygninger og to opførte anlæg. Driftskoden kan bruges som et ekstra filter i anlægsarket. [Felter og optælling](windows/README.md#bbr-og-dar-i-excel)
