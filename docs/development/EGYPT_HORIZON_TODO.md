# LIALO — TODO List pro další iteraci (Egypt horizont, hory a zbývající úkoly)

Tento TODO list zachycuje konkrétní vizuální chyby z živého hraní (stav po commitu `791c880`), které je potřeba opravit v další iteraci.

---

## 1. P0 — Odstranit bílé průsvitné šestiúhelníkové mraky a uříznutý horizont v Egyptě

### Zjištěné problémy ze screenshotů

1. **Průsvitné ploché mraky plující přes mapu a okrajové hory (`EgyptHorizonCloud_*` / `egypt_cloud_bank.glb`):**
   - Při oddálení kamery (např. na `14 %`) a u okrajů mapy se přes hory i terén vykreslují poloprůhledné bílošedé šestiúhelníky.
2. **Viditelné světlé „bílo“ / prázdný horizont a rovné oříznutí mapy i Nilu:**
   - Stávající okrajové hory jsou příliš malé a místy rozestoupené (zejména severní horizont a průchod Nilu), takže za nimi prosvítá prázdná světlá obloha a rovný konec terénní desky i vodního koryta.

### Úkoly k implementaci

- [x] **Kompletně odstranit bílé průsvitné mraky (`EgyptHorizonCloud_*`)** v `scripts/world/egypt_campaign_world_builder.gd` (`_build_horizon_clouds_and_heat_haze`) — ne jen posouvat dále, ale tyto ploché modely `egypt_cloud_bank.glb` v kampani úplně vypnout / smazat.
- [x] **Nahradit okrajové hory obrovskými monumentálními horskými masivy** v `scripts/world/egypt_campaign_world_builder.gd` (`_build_distant_desert_mountains()`):
  - Výrazně zvětšit měřítko i výšku hor (`2.5×–4×` vyšší a širší vrstvené masivy v přední i zadní řadě) kolem celého obvodu (S / J / V / Z).
  - Překrýt severní horizont i konec koryta Nilu mohutným vzdáleným pohořím / kaňonem tak, aby ani při nízkém šikmém úhlu kamery a při max. oddálení (`14 %`) nikdy nebyla vidět rovná hrana desky ani uříznutá řeka nebo světlé prázdno za horami.
- [x] Zkontrolovat mlhu a horizont v `scripts/ui/regional_env_diorama_25d.gd` (`_apply_era_atmosphere("antika")`) a omezit případný sklon/výšku kamery tak, aby horizont vždy končil za hřebeny obrovských hor.

### Referenční screenshoty z hraní

![Viditelný rovný okraj mapy, uříznutý konec Nilu a nízké hory odhalující bílo-béžový horizont](todo_refs/egypt_horizon_cutoff_todo.jpg)

![Bílé průsvitné šestiúhelníkové mraky přes okrajové hory a viditelné prázdné okraje vlevo nahoře při 14 % zoomu](todo_refs/egypt_white_clouds_edge_todo.jpg)

---

## 2. Další otevřené položky z předchozí iterace

- [x] **Power karty — odstranit zbytky krémových okrajů u starších karet:** doladit `tools/composite_power_card_art.py` pro zbývajících ~7 karet (`SPEC_CHRONOS`, `SPEC_JESTER`, `SPEC_MAGNET`, `SPEC_CROWN`, `SPEC_MIDAS`, `SPEC_ERA_RA`, `SPEC_ERA_TOMMY`), kde teplé podbarvení `GULA` blokovalo vyříznutí vnitřního okna, a přegenerovat všechny `assets/cards/SPEC_*.png`.
- [ ] **Kontextové animované intro před bitvou:** vytvořit animovanou vizitku/medailon s krátkou animací představující nepřítele a střet před duelem místo pravého informačního panelu.
- [ ] **Rozšíření standardu na další kampaně (až po finálním schválení Egypta):** adaptovat ověřené terénní materiály, vegetaci a obvodové hory na Řím, Středověké Čechy, Věk zámořských objevů a Chicago 1929.
- [ ] **Finální Windows Desktop `.exe` export a herní průchod** po uzavření výše uvedených úprav.
