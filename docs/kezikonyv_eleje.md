## 3. Első lépések

Az EPVI szövegszerkesztő az Enterprise 128-hoz. A vi és a vim mintájára
működik: aki ismeri a vimet, azonnal tudja használni, aki nem, az ebből a
fejezetből megtanulhatja az alapokat. A felülete angol, mint a vimé, ez a
kézikönyv magyar. A program 80 oszlopos szöveges képernyőn fut, egy
megnyitott fájl legfeljebb kb. 63 KB lehet (128 KB-os gépen kb. 25 KB), és
egyszerre több fájl is nyitva lehet, akár két ablakban egymás mellett.

A kézikönyv felépítése: az 1. fejezet a telepítés, a 2. fejezet nyolc
lépésben, képekkel végigvezet a legfontosabb funkciókon (gyors kezdés), ez
a 3. fejezet az alapokat foglalja össze táblázatokban. A 4–6. fejezet az
indítást, a képernyőt és a módokat írja le, a 7. fejezet a teljes
funkciólista, a 8. a programírás az EPVI, az EPBASH shell és az EPZ80
debugger együttes használatával, a 9. a többfájlos projektek létrehozása és
használata lépésenként, a 10. a BASIC és a gépi kód együttes hibakeresése
(EPVI, EPBA, EPZ80), a 11. a tudnivalók és korlátok, a 12. a német
Enterprise 128, a 13. a fordítás és a tesztek (fejlesztőknek). A függelék
verziónként sorolja fel a funkciókat: előbb egy
rövid táblázat, utána a részletes változások.

### Az első indítás

Másold az `EPVI.COM` fájlt a lemezre vagy az SD kártyára, és BASIC-ből
indítsd el:

    LOAD "EPVI.COM"

Emulátorban (ep128emu, `FILE:` eszköz) a parancs `LOAD "FILE:EPVI.COM"`.
A részleteket a 4. fejezet írja le. Indulás után üres puffert látsz, a
státuszsorban a verzióval:

![Indulás](kepek/welcome.png)

### Normál mód és beszúró mód

Ez a legfontosabb tudnivaló: az EPVI **normál módban** indul. Itt a
billentyűk parancsok, nem írnak a szövegbe: a `j` például egy sorral
lejjebb visz, az `x` töröl egy karaktert. Írni **beszúró módban** lehet. Az
`i` billentyű vált át, a státuszsorban ekkor `-- INSERT --` látszik. Innen
az **ESC** visz vissza normál módba.

| Billentyű (normál módban) | Hatás |
|---|---|
| `i` / `a` | beszúrás a kurzor elé / mögé |
| `o` / `O` | új sor a mostani alá / fölé, és beszúrás |
| `A` / `I` | beszúrás a sor végére / elejére |
| ESC | vissza normál módba (beszúró módból) |

Ha elakadsz, nyomj ESC-et, és máris normál módban vagy.

### Egy fájl megnyitása, mentése, kilépés

A parancsokat a `:` billentyűvel kezded, a státuszsorban írod be, és
ENTER-rel hajtod végre:

| Parancs | Hatás |
|---|---|
| `:e LEVEL.TXT` | a fájl megnyitása (ha nincs ilyen, új fájl lesz) |
| `:w` | mentés |
| `:w UJ.TXT` | mentés más néven |
| `:q` | kilépés (a BASIC-be) |
| `:wq` vagy `ZZ` | mentés és kilépés |
| `:q!` | kilépés mentés nélkül |

A fájlnév elejét elég beírni, a TAB kiegészíti (`:e LE` TAB → `:e LEVEL.TXT`).
Ha a fájl módosult, és nincs mentve, a `:q` nem lép ki, hanem szól.

### Mozgás a szövegben

Normál módban a nyilak mellett a vim billentyűi is mozgatnak:

| Billentyű | Hatás |
|---|---|
| `h` `j` `k` `l` | balra, le, fel, jobbra |
| `w` / `b` | a következő / előző szó eleje |
| `0` / `$` | a sor eleje / vége |
| `gg` / `G` / `25G` | a fájl eleje / vége / a 25. sor |
| `Ctrl-F` / `Ctrl-B` | lapozás előre / vissza |
| `/szó` ENTER | keresés előre, `n` a következő találat |

Egy szám a parancs előtt ismétlést jelent: `5j` öt sorral lejjebb visz.

### Szerkesztés

| Billentyű | Hatás |
|---|---|
| `x` | a kurzor alatti karakter törlése |
| `dd` | a sor törlése (`3dd`: három sor) |
| `yy` | a sor másolása |
| `p` / `P` | beillesztés a kurzor után / elé |
| `u` / `Ctrl-R` | visszavonás / újra |
| `.` | az utolsó változtatás megismétlése |
| `cw` | a szó átírása (törli, és beszúró módba lép) |

A vim „nyelve” az **operátor + mozgás**: a `d` (törlés), a `c` (átírás) és
az `y` (másolás) után egy mozgás mondja meg, mire vonatkozik. A `dw` egy
szót töröl, a `d$` a sor végéig, a `dG` a fájl végéig, a `y3j` a mostani és
a következő három sort másolja. A 7. fejezet az összes lehetőséget sorolja
fel.

### Egy rövid példa

1. `:e FILE:PROBA.TXT` ENTER: új fájl (emulátorban a `FILE:` előtaggal).
2. `i`, majd írd be: `Hello Enterprise!`, utána ENTER és egy második sor.
3. ESC: vissza normál módba.
4. `gg` a fájl elejére, `w` a második szóra, `cw` és írd be: `EPVI`, ESC.
   Az első sor most: `Hello EPVI!`.
5. `u` visszavonja, `Ctrl-R` újra elvégzi.
6. `:wq` ENTER: mentés és kilépés.

### Súgó

A `:help` két oldalon foglalja össze a billentyűket és a parancsokat.
Bármely billentyű lapoz, az ESC visszavisz a szöveghez.

![A súgó első oldala](kepek/help1.png)

### Hol tovább?

Ha az alapok mennek, érdemes megnézni ezeket:

* vizuális mód (`v`, `V`, `Ctrl-V`): kijelölés, és a művelet a kijelölt részen;
* keresés és csere reguláris kifejezésekkel (`/`, `:%s/régi/új/g`);
* több fájl és két ablak (`:e`, `:ls`, `:sp`, `:vs`);
* két fájl összevetése (`:diffsplit`), behajtás (`zf`), live grep (`\g`);
* BASIC-program futtatása közvetlenül az EPVI-ből (`:run`, az EPBASH shell-lel).

A regex puska (`EPVI_regex_puska.pdf`) és a vim gyorstalpaló
(`epvi_gyorstalpalo.pdf`) egy-egy lapon foglalja össze ezeket.
