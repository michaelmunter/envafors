# Ret optællingen for de tre ejendomme

1. Åbn **Data → Forespørgsler og forbindelser** i Excel. Dobbeltklik på **BFEopslag**, og vælg **Avanceret editor**.
2. Erstat hele teksten med [den rettede BFEopslag.pq](windows/BFEopslag.pq). Vælg **Udført → Luk og indlæs**. Behold forespørgslen som forbindelse.
3. Vælg **Data → Opdater alle**, og vent til opdateringen er færdig. Filtrér derefter **Ejendomme** på de tre BFE-numre og sammenhold med tallene herunder.

| BFE | Antal opførte bygninger | Antal opførte anlæg |
|---|---:|---:|
| 2505748 | 0 | 0 |
| 2479352 | 2 | 2 |
| 5367073 | 14 | 15 |

Tallene er fra den offentlige registerkontrol den 18. december 2026. På 2505748 kan du fortsat se den projekterede bygning i **Bygninger**. Hvis de tre ejendomme var de eneste uafklarede, og ingen nye fejl er kommet til, forventes **UafklaredeBFE = 0** i begge rækker på **Optælling**. Hvis et antal stadig er tomt, så kopiér den nye **Bemærkning** for det BFE.
