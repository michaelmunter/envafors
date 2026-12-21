# Ryd det ubrugte område på Ejendomme én gang

**Ctrl+End landede på U1048576.** Excel regner altså arket som brugt helt til nederste række. Prøv denne rettelse, før du bruger tid på at ændre opslagsformlerne.

1. Gem en kopi af arbejdsbogen. På **Ejendomme**, ryd eventuelle filtre og find den sidste række, du skal bevare. Medtag også manuelle noter og eventuelle kladder uden BFE.
2. Klik i ejendomstabellen, og vælg **Tabeldesign → Tilpas tabelstørrelse**. Hvis området fortsætter under de rækker, du bruger, så ret **kun sidste rækkenummer**. Behold alle tabelkolonner. Hvis området allerede passer, så luk dialogen.
3. Ryd det overflødige område **under** de data, du vil beholde. Hvis sidste række fx er **250**, så skriv `A251:U1048576` i **navnefeltet** til venstre for formellinjen, og tryk **Enter**. Erstat 251 med dit eget første ubrugte rækkenummer. Vælg **Hjem → Ryd → Ryd alt**. Det fjerner også formatering og eventuelle formler, der er kopieret for langt ned.
4. Gem, luk arbejdsbogen og åbn kopien igen. Tryk **Ctrl+End** på **Ejendomme**. Når markøren lander omkring sidste reelle datarække, så prøv din normale **Ctrl+B**-søgning med **Søg i → Værdier**.

Du kan fortsat tilføje en ny ejendom i næste tabelrække. [Microsofts vejledning om at nulstille sidste celle](https://support.microsoft.com/da-dk/excel/locate-and-reset-the-last-cell-on-a-worksheet)
