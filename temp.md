# Find årsagen til de tre uafklarede BFE

1. Brug de allerede indlæste data. Åbn **Ejendomme**, filtrér **BFE** på **5367073**, **2505748** og **2479352**, og kopiér **BFE** og hele **Bemærkning** for hver række. Klik i cellen for at se teksten i formellinjen.
2. Åbn **Bygninger**, ryd alle filtre (også **BBR-status**), og filtrér derefter kun på de tre BFE-numre. Notér antallet af synlige rækker pr. BFE.
3. Send de tre bemærkninger og rækkeantallene. Så kan vi se, om beskeden **Jordstykkereference mangler eller er uafklaret** går igen, og om der også mangler detaljerækker.

| BFE | Bygningsrækker i OIS, 18. december 2026 | Heraf opførte | Opførte tekniske anlæg |
|---|---:|---:|---:|
| [5367073](https://www.ois.dk/api/property/GetPropertyFromBFE?bfe=5367073) | 16 | 14 | 15 |
| [2505748](https://www.ois.dk/api/property/GetPropertyFromBFE?bfe=2505748) | 1 | 0 | 0 |
| [2479352](https://www.ois.dk/api/property/GetPropertyFromBFE?bfe=2479352) | 2 | 2 | 2 |
