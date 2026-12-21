# Vis CVR ved siden af BFE i de tre ark

1. Brug den eksisterende kolonne `CVR` i tabellen `BFE_liste` på **Ejendomme** som kilde. BFE og CVR skal stå på samme række.
2. Åbn **BFEopslag** i Power Query. Vælg **Avanceret editor**, erstat koden med [BFEopslag.pq](windows/BFEopslag.pq), og tryk **Udført**.
3. Åbn derefter **Ejendomme** (forespørgslen til **Registerdata**), **Bygninger** og **Tekniske anlæg** i samme editor. I hver forespørgsel finder du linjen `Valg = Table.SelectColumns(...)`. Lige efter `"BFE",` indsætter du `"CVR",`. Behold resten af linjen, så dine valgte kolonner følger med.
4. Vælg **Luk og indlæs**. Brug **Data → Opdater alle**, og kontrollér ét BFE fra **Ejendomme**. Dets CVR skal stå lige efter BFE på registerrækken og på hver tilhørende bygnings- og anlægsrække.

Hvis du bruger standardkolonnerne, kan du kopiere de tre komplette forespørgsler her. [Ejendomme → Registerdata](windows/Ejendomme.pq) · [Bygninger](windows/Bygninger.pq) · [Tekniske anlæg](windows/TekniskeAnlaeg.pq)
