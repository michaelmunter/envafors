# Opdatér BBR-arkene i Excel

1. Åbn **Data → Forespørgsler og forbindelser**. Åbn hver af de fem eksisterende forespørgsler i **Avanceret editor**, og erstat koden med indholdet i den tilsvarende fil. Start med **BFEopslag**.

   | Forespørgsel i Excel | Kode |
   | --- | --- |
   | BFEopslag | [BFEopslag.pq](windows/BFEopslag.pq) |
   | Bygninger | [Bygninger.pq](windows/Bygninger.pq) |
   | Tekniske anlæg | [TekniskeAnlaeg.pq](windows/TekniskeAnlaeg.pq) |
   | Ejendomme | [Ejendomme.pq](windows/Ejendomme.pq) |
   | Optælling | [Optaelling.pq](windows/Optaelling.pq) |

2. Behold **BFEopslag** som forbindelse og de øvrige forespørgsler på deres nuværende ark. Vælg **Data → Opdater alle**. Hvis Excel spørger om adgang til EBR, vælg **Web API** og brug samme Datafordeler-nøgle som til BBR og DAR.
3. Filtrér **Tekniske anlæg** på BFE **5367105**. Nødstrømsforsyningsanlægget skal stå med **3 - Under opførelse** og **1 - I drift**. På **Ejendomme** er der tre opførte bygninger og nul opførte anlæg for samme BFE. På BFE **5369370** skal du kunne se fem anlægsrækker. Vælger du **6 - Opført** i kolonnen **BBR-status**, får du de to opførte anlæg.

**Bygninger** og **Tekniske anlæg** viser også fund med historisk, fejlregistreret, uoplyst eller ukendt status. **Ejendomme** og **Optælling** tæller opførte objekter. Gennemgå **Bemærkning** på ejendomme med en tom optælling. [Felter og optælling](windows/README.md#bbr-og-dar-i-excel)
