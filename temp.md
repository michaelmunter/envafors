# Vis samme GPS-tekst på Registerdata og Ejendomme

1. Åbn **BFEopslag** i Power Query. Vælg **Avanceret editor**, erstat koden med [BFEopslag.pq](windows/BFEopslag.pq), og vælg **Udført → Luk og indlæs**. Opdatér forespørgslen **Ejendomme**, som indlæses på **Registerdata**.
2. Brug kolonnen **GPS** i ejendomstabellen på **Ejendomme**. Hedder den **Google Maps**, så omdøb den til **GPS**. Indsæt denne formel i den første datarække, og lad Excel udfylde kolonnen.

```excel
=T(XOPSLAG(FJERN.OVERFLØDIGE.BLANKE(BFE_liste[@BFE]&"");BBR_Ejendomme[BFE];BBR_Ejendomme[GPS];""))
```

3. Slå **Ombryd tekst** til i GPS-kolonnen på begge ark. BFE **10104172** skal vise de samme tre koordinatpar på begge ark, ét par pr. linje.

**Kopiér til Maps.** Ved ét punkt kan du kopiere GPS-cellen direkte fra **Ejendomme**. Vil du kun have ét af flere punkter, så vælg GPS-cellen på **Registerdata**, markér det ønskede talpar i formellinjen, tryk **Ctrl+C** og derefter **Esc**. På **Ejendomme** viser formellinjen selve opslaget. Du kan også kopiere hele cellen til Notesblok og markere én linje dér.
