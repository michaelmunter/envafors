# Hent GPS for alle BFE og vis ét koordinatpar pr. linje

1. Åbn **BFEopslag** i Power Query. Vælg **Avanceret editor**, erstat hele koden med [BFEopslag.pq](windows/BFEopslag.pq), og vælg **Udført → Luk og indlæs**.
2. Opdatér forespørgslen **Ejendomme**, som indlæses på **Registerdata**. Din nuværende GPS-formel på **Ejendomme** henter også linjeskiftene.
3. Markér GPS-kolonnens dataceller på **Registerdata** og vælg **Hjem → Ombryd tekst**. Gør det samme på **Ejendomme**. Hvis du stadig kun ser første linje, vælg **Hjem → Formatér → Tilpas rækkehøjde automatisk**.

**Kopiér til Google Maps.** Ved ét punkt kan du kopiere hele GPS-cellen fra **Ejendomme**. Ved flere punkter vælger du GPS-cellen på **Registerdata**, markerer én linje i formellinjen og trykker **Ctrl+C**. Tryk **Esc**, og sæt linjen ind i Google Maps med **Ctrl+V**.
