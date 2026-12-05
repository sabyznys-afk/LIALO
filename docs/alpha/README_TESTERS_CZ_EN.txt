========================================================================
LIALO — Alpha v0.2.0 (Tester Build / Testovací verze)
Fujira Studios • Historical Prší Roguelike & Deckbuilder
========================================================================

[CZ] JAK HRÁT A TESTOVAT
-----------------------
1. Rozbal celou složku kamkoli na disk (např. D:\LIALO_Alpha\) a spusť LIALO.exe.
   (Pokud Windows SmartScreen zobrazí varování u nepodepsaného exe, klikni na
    „Další informace“ → „Spustit přesto“.)
2. Hra je výchoze v ČEŠTINĚ. V „NASTAVENÍ“ (ikona ozubeného kola) lze kdykoli
   přepnout Čeština / English, Velké písmo HUD i Barvoslepý režim.
3. Obsah Alpha v0.2:
   - 5 historických ér (Egypt, Řím, Středověk, Éra pirátů, Prohibice) × 4 města = 20 duelů
   - 20 Mocných karet rozdělených do 4 tříd (Mág, Rytíř, Zloděj, Kupec)
   - Kovárna balíčku (Deck Forge), Obchod, Polní tábor, 1-ze-3 kořist, 3hvězdičkové výzvy
   - Prokletí Pěti Pečetí & Ouroboros Endless režim
   - LAN / Radmin-ZeroTier VPN Multiplayer (až 4 hráči)

OVLÁDÁNÍ V BITVĚ:
- Dvojklik na kartu nebo [W]  : Zahraje vybranou kartu
- Pravý klik                 : Připraví/zruší kombo stejné hodnoty (8 + 8, Eso + Eso...)
- [S] / [D]                  : Lízne kartu z balíčku
- [R] nebo [1][2][3]         : Seřadí karty v ruce
- [I]                        : Přehled Dobíracího & Odhazovacího balíčku
- [L]                        : Záznam boje (Combat Log)
- [SPACE] / [TAB]            : Přepne pohled Stůl / Ruka (sázka mečem & stolní relikvie)
- [V]                        : Jednorázové veto ruky před 1. tahem
- [F1]                       : Pravidla & přehled efektů
- [F12]                      : HLÁŠENÍ CHYB (uloží screenshot + diagnostiku a zkopíruje do schránky!)

UKLÁDÁNÍ & RESET POSTUPU:
- Pozice a profil se ukládají do: %APPDATA%\Godot\app_userdata\LIALO — Fujira Studios\ (starší pozice z „Fujara Studios“ se při prvním spuštění přenesou automaticky).
- Automatická záloha lialo_profile.cfg.bak se vytváří před každým uložením.
- Pro test nového průchodu použij v Nastavení tlačítko „Resetovat Alpha postup“
  (vyžaduje dvojí potvrzení kliknutím).

HLÁŠENÍ CHYB ([F12]):
- Kdykoli narazíš na bug, vizuální zásek nebo chybu textu, stiskni [F12]
  (nebo tlačítko v Nastavení). Diagnostika i PNG snímek se uloží do složky
  alpha_reports/ uvnitř app_userdata a shrnutí se rovnou zkopíruje do schránky!

------------------------------------------------------------------------

[EN] QUICK PLAYTEST GUIDE
-------------------------
1. Extract the folder anywhere and launch LIALO.exe.
   (On Windows SmartScreen for an unsigned Alpha binary, click "More info" -> "Run anyway".)
2. Language defaults to Czech; open Options (gear icon) anytime to switch to English,
   enable Large Text HUD, or toggle Colorblind Suits.
3. Combat Controls: Double-click or [W] Play • Right-click Stage Combo • [S/D] Draw •
   [R] or [1/2/3] Sort • [I] Pile Inspector • [L] Combat Log • [SPACE/TAB] Table View •
   [V] Opening Veto • [F1] Rules Guide • [F12] Save Screenshot & Diagnostics Report.
4. Use [F12] whenever you spot a bug or UI glitch — report + PNG are saved locally
   and a summary is copied directly to your clipboard.
