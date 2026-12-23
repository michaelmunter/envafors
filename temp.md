# Vis alle koordinater fra én GPS-celle i Google My Maps

1. Hent [GPS.csv](windows/GPS.csv) med **Download raw file** på GitHub. Åbn filen i **Notesblok**. Første linje er `Latitude,Longitude`.
2. På **Registerdata** vælger du GPS-cellen. Klik inde i **formellinjen**, markér hele koordinatteksten og tryk **Ctrl+C** og derefter **Esc**. På den måde får du alle linjer som ren tekst.
3. I Notesblok sætter du markøren på linjen under `Latitude,Longitude`, trykker **Ctrl+V** én gang og gemmer med **Ctrl+S**. Hver linje fra Excel er nu ét punkt i CSV-filen.
4. Log ind på [Google My Maps](https://www.google.com/maps/d/), opret et kort og vælg **Importér** i et tomt lag. Vælg `GPS.csv`. Vælg **Latitude** som breddegrad og **Longitude** som længdegrad, hvis du bliver spurgt. Hvis der skal vælges en titel til markørerne, kan du bruge **Latitude**.

**Næste ejendom:** Behold første linje i CSV-filen, erstat koordinaterne og gem. På kortet kan du genbruge samme lag via **⋮ → Genimportér og flet → Erstat alle elementer**. [Googles importvejledning](https://support.google.com/mymaps/answer/3024836?hl=da)
