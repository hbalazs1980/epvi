# EPVI 1.24.3 – vim-szerű szövegszerkesztő Enterprise 128-ra

Az EPVI egy kicsi és gyors szövegszerkesztő az Enterprise 128-hoz, a vi/vim
mintájára. 80 oszlopos szöveges képernyőn fut. Z80 assemblyben készült, és
EXOS 5-ös típusú .COM program (kb. 58 KB, a végén a 256 KB-tól betöltődő
kiegészítő kóddal). A felülete angol, ahogy a vimé is.
Akinek a vim a kezében van, azonnal tudja használni.

![Indulás](kepek/welcome.png)

## Tartalom

1. Indítás (valódi gépen és emulátorban)
2. A képernyő
3. Módok
4. Teljes funkciólista: mozgás, görgetés, beszúrás, szerkesztés, operátorok,
   szövegobjektumok, vizuális mód (blokkos is), keresés és reguláris
   kifejezések, live grep, regiszterek, makrók, jelek, ex parancsok,
   pufferek, ablakok (egymás alatt és egymás mellett), fájlfa panel
   (`:tree`), két fájl összevetése
   (diff), behajtás (folding), parancssori előzmények, szintaxiskiemelés,
   programozás (`gd`, `gf`, hibalista, többfájlos projekt, BASIC sorszámok),
   swap fájl, nagy fájlok részekben, beállítások
5. Többfájlos projektek: létrehozás és használat, lépésenként képekkel
6. Hibakeresés: BASIC és gépi kód együtt (EPVI, EPBA, EPZ80), képekkel
7. Tudnivalók és korlátok
8. Német Enterprise 128
9. Forrás, fordítás, dokumentáció (`docs.sh`) és tesztek

A változások verziónként (rövid táblázat, utána a részletek) rögtön itt
következnek, a kézikönyvben a függelékben vannak.

---

### Verziók röviden: funkciólista verziónként

Minden verzió egy sorban: mikor jelent meg, és mit hozott. A részletek a
tábla után jönnek, a legújabbal kezdve.

| Verzió | Dátum | Új funkciók |
|---|---|---|
| 1.24.3 | 2027-01-01 | írásvédett lemeznél 128 KB-on is azonnal hibaüzenet, téves „written” nélkül; 128 KB-on a `:2,4w` nem írja ki a teljes fájlt |
| 1.24.2 | 2026-12-31 | a második tesztkör javításai: írásvédett lemeznél üzenet a megállás helyett; `:2,4w` hibaüzenet, mappa létrehozása és üzenet, mint a `:w`-nél; az `f` `t` újra gyors; 128 KB-on a `:diffsplit` nem oszt |
| 1.24.1 | 2026-12-31 | a végleges kiadás előtti mélyteszt javításai: `:2,4w név` csak a sorokat írja; ablakonként saját alternatív puffer; messzi ugrásnál középre kerül a sor; ékezetes betű `R` módban és `f` `t` `F` `T` után |
| 1.24 | 2026-12-31 | ablakok és pufferek úgy, mint a vimben: `:diffsplit` egymás alá, `:vert diffsplit` egymás mellé; `:vertical`, `:sb`, `:sbn`, `:sbp`, `:bfirst`, `:blast`, `:hide`; `Ctrl-W` `h` `j` `k` `l` irány szerint, `t` `b` `x` `r` `H` `J` `K` `L` `^`; a `:bd` bezárja a puffer ablakát; javítva a diff színezése (1.21 óta rossz volt); indítási védelem EXOS 2.0-val is; `:eptest` az EPSUITE-nak |
| 1.23 | 2026-12-31 | bárhonnan indítható: az `EPVI.RC`-t a program mellől is beolvassa (például `Q:\BIN`); a `/` a fájlnevekben `\` lesz; nem létező mappába mentésnél megkérdezi, létrehozza-e |
| 1.22 | 2026-12-30 | `:run!`: a `.bas` fájlt az EPBASH `basc` fordítójával lefordítja és futtatja, a `bash.rc` átírása nélkül |
| 1.21.2 | 2026-12-30 | javítások a teljes csomag mélytesztje után: a `:%s` nagy fájlon lefagyott (1.21 óta), a 63 KB-nál nagyobb ékezetes fájl részekben is ékezetes; ékezetes betű a `:` `/` `?` sorban, a `~` `gU` `gu` az ékezetes betűket is váltja |
| 1.21.1 | 2026-12-30 | gyorsabb fájlbetöltés és mentés (a mentés kétszer olyan gyors), javítás: egy ékezetes fájl, amelyben később egy szokatlan bájt jön, megtartja az ékezeteit |
| 1.21 | 2026-12-29 | magyar ékezetes betűk: UTF-8 fájlok olvasása és írása, gépelés ALT + magánhangzóval; a külső joystickok mozgatják a kurzort (mint az EPBASH-ban) |
| 1.20.5 | 2026-12-29 | a 23h kód ismét a gép saját jelével látszik (angol és magyar gépen `£`), mint az Enterprise 128 többi programjában |
| 1.20.4 | 2026-12-28 | gyorsabb indulás: a betűkészlet beolvasása egyetlen EXOS hívással |
| 1.20.3 | 2026-12-28 | javítás: a `:help` bezárása után a fájlfa panel és az egymás melletti ablak is újrarajzolódik |
| 1.20.2 | 2026-12-28 | javítás: a szűk belsejű betűk (D, B, O, C, 0, 8 és társaik) a kiemelt szavakban rendes alakjukban látszanak, így nem téveszthetők össze |
| 1.20.1 | 2026-12-28 | javítás: a kiemelt (vastag) D, B, O, 0 és 8 nem tömör négyzet, például a `DB` olvasható |
| 1.20 | 2026-12-28 | gyorsabb nagy fájlokon (1 MB-os gépen, 60 KB): `:s` legfeljebb háromszor, `:>` kétszer, a keresés két és félszer gyorsabb, `:g` negyedével; javítás: ha a csere közben betelik a memória, a `:s` nem töröl szöveget, és nem akad meg |
| 1.19.2 | 2026-12-26 | javítás: nem omlik össze, ha a fájl végén lévő bővítő kódot nem találja (például más néven indítva); a kézikönyvben külön fejezet a német gépről, gyors kezdés fejezet képekkel, kattintható tartalomjegyzék oldalszámokkal; külön fejezet a többfájlos projektekről, és a BASIC és gépi kód együttes hibakereséséről (EPBA, EPZ80), lépésenként képekkel |
| 1.19.1 | 2026-12-26 | német Enterprise 128-on is: a kapcsos és szögletes zárójel, a visszaper, a cső, a tilde és a kukac angol alakban látszik (nem umlautként), német billentyűzettel tesztelve; angol gépen a `#` nem `£` |
| 1.19 | 2026-12-25 | gyorsabb képernyő: gépelés, `j` `k`, `Ctrl-F` kb. kétszer gyorsabb; `:s` és keresés gyorsabb; javítás: sorszám a tördelt sor után |
| 1.18.1 | 2026-12-25 | verziónkénti funkciólista a README-ben és a kézikönyvben |
| 1.18 | 2026-12-25 | `K` súgó a kurzor alatt (Z80 utasítás, EXOS hívás, port); második bővítő szegmens, a fájlfa 200 nevet mutat |
| 1.17.1 | 2026-12-24 | keskenyebb fájlfa panel (23 + 56 oszlop) |
| 1.17 | 2026-12-24 | fájlfa panel (`:tree`); a hibalista a `/` jelet is érti |
| 1.16 | 2026-12-24 | 63 KB-nál nagyobb fájlok részekben (`:part`); regex `\{n,m}`; `gf`; projekt `ERRORS.ERR` egy szinttel feljebb |
| 1.15.1 | 2026-12-24 | javítás: az első `:cn` a `:run` után |
| 1.15 | 2026-12-24 | `gd` `gD` `gO`; hibalista (`:cn` `:cp` `:cc` `:cl`); BASIC `:renum` és automatikus sorszám; zárójelpár; C és shell kiemelés, `:syntax off`; swap fájl és `:recover`; vizuális `.`; vim-rövidítések az ex parancsokban |
| 1.14 | 2026-12-24 | szintaxiskiemelés BASIC-hez és Z80 assemblerhez |
| 1.13.1 | 2026-12-24 | `:run`, `:debug`, `:echo` javítások mélyteszt után |
| 1.13 | 2026-12-24 | assembler forrás fordítása és futtatása (`:run`), léptetés az EPZ80-nal (`:debug`), `:echo` |
| 1.12.1 | 2026-12-24 | PDF kézikönyv, mélyteszt-javítások |
| 1.12 | 2026-12-24 | BASIC program futtatása az EPVI-ből (`:run`), visszatérés (`:epvi`) |
| 1.11 | 2026-12-23 | parancssori előzmények, `:s///c`, incsearch, behajtás (folding), sok vim-egyezési javítás |
| 1.10.2 | 2026-12-23 | javítás: új fájl mentése EXDOS-on sikertelen megnyitás után |
| 1.10.1 | 2026-12-19 | gyors sima keresés, javítások (undo kurzor, `viw`, `@@`, `:t`) |
| 1.10 | 2026-12-19 | regex csoportok `\( \)` `\|` `\1`–`\9`; `docs.sh` PDF puskák |
| 1.9 | 2026-12-19 | `"1`–`"9` és `"-` törlés-regiszterek, hexa `Ctrl-A`/`Ctrl-X`, `:g` + `:normal` |
| 1.8 | 2026-12-19 | ugráslista (`Ctrl-O`/`Ctrl-I`), `:set ts sw et`, `EPVI.RC`, `:sort`, lemeznevek TAB-kiegészítése |
| 1.7 | 2026-12-19 | függőleges osztás (`:vs`), két fájl összevetése (diff, `]c` `[c` `do` `dp`) |
| 1.6.1 | 2026-12-19 | javítás: kijelölés és hlsearch a jó helyen |
| 1.6 | 2026-12-19 | nagy pufferek kb. 63 KB-ig; gyors `{` `}` `ip` `ap` és visszafelé keresés |
| 1.5 | 2026-12-19 | saját visszavonási napló (16 KB), regiszterek saját szegmensben |
| 1.4 | 2026-12-19 | javítások a vim 9.1-gyel összevetett teszt alapján |
| 1.3 | 2026-12-19 | regiszterek, reguláris kifejezések, hlsearch, live grep (`\g`), blokkos vizuális mód, `Ctrl-N`/`Ctrl-P`, `:set wrap`, TAB-kiegészítés, súgóoldalak |
| 1.2 | 2026-12-18 | több puffer (`:e` `:ls` `:b` `:bn` `:bp` `:bd` `:wa` `:qa`), két ablak (`:sp` `:new` `:close` `:only` `Ctrl-W`) |
| 1.1 | 2026-12-18 | `.` ismétlés, makrók, jelek, vizuális mód, szövegobjektumok, `g` parancsok, `Ctrl-A`/`Ctrl-X`, ex tartományok (`:d` `:y` `:m` `:t` `:j` `:g` `:v`), `:set ic scs ai`, build azonosító a státuszsorban |
| 1.0 | 2026-12-18 | az első működő változat: normál, beszúró és parancssori mód, mozgások, operátorok (`d` `c` `y`), `u` visszavonás, `:w` `:q` `:e`, keresés, gyors görgetés |

### Újdonságok az 1.24.3-ban

Javítás, új funkció nincs.

* Írásvédett lemezre (vagy üres meghajtóra) mentéskor most 128 KB-on is
  rögtön üzenet jön (`E: Write protected disk`), mint 256 KB-tól. Az EPVI
  nem áll meg, nem ír téves „written” üzenetet, a puffer módosított
  marad, és a `:wq` nem lép ki. Kilépéskor az EXDOS kérdése visszaáll a
  BASIC-nek és a többi programnak.
* 128 KB-on a `:2,4w név` eddig a teljes fájlt írta ki (a sorok kiírása
  256 KB-tól van). Most `E: needs 256 KB or more` üzenet jön, és a fájl
  nem változik.
* A mentés sebessége nem változott (60 KB-os fájl: 128 KB-on 168 helyett
  165, 1 MB-on 141 kép, mint eddig). Funkció nem került ki.

### Újdonságok az 1.24.2-ben

A második tesztkör javításai, új funkció nincs.

* `:2,4w név`: ha a fájl nem írható (például rossz név), a hibaüzenet
  eddig nem jelent meg. Most megjelenik.
* `:2,4w név` nem létező mappába: most ugyanúgy megkérdezi, létrehozza-e
  a mappát, mint a `:w`.
* `:2,4w név` után most ugyanaz az üzenet jön, mint a `:w` után:
  `"név" 3L, 42B written`.
* Az 1.24.1-ben az `f` `t` `F` `T` hosszú soron kb. 16%-kal lassabb lett
  (az ékezetes keresés miatt). Most újra olyan gyors, mint az 1.24-ben.
* Írásvédett lemezre (vagy üres meghajtóra) mentéskor az EXDOS a saját,
  az EPVI mögött nem látható képernyőjén kérdezett (Retry or abort), ezért
  az EPVI megállni látszott. Ha ilyenkor A-t nyomtál, az EPVI tévesen azt
  írta, hogy a fájl elkészült. Most 256 KB-tól a hiba rögtön üzenetként
  jön (`E: Write protected disk`), a puffer módosított marad, és a `:wq`
  nem lép ki. Kilépéskor az EXDOS kérdése visszaáll a BASIC-nek és a
  többi programnak. (Az 1.24.3-tól 128 KB-on is.)
* 128 KB-on a `:diffsplit név` megosztotta az ablakot, pedig ott diff
  nincs. Most csak az `E: needs 256 KB or more` üzenet jön.
* 128 KB-on az 1.24 új ablak- és pufferparancsai (`:sb`, `:vert`,
  `:bfirst` stb.) `E492: Not an editor command` üzenetet adnak, mert ott
  nem léteznek.

### Újdonságok az 1.24.1-ben

A végleges kiadás előtti mélyteszt javításai. Új funkció nincs, minden
pont hiba volt, amit a teszt talált. Az ablakokat, a puffereket és a diffet
400 véletlen lépéssorral, a többi parancsot 1018 esettel vetettem össze a
valódi vim 9.1-gyel.

* `:2,4w név` eddig a teljes fájlt írta ki. Most csak a megadott sorokat,
  ékezetekkel együtt, ahogy a vim. Ha a név a puffer saját fájlja, `!`
  kell hozzá (`:2,4w!`), különben `E140: Use ! to write partial buffer`.
* Diff közben az ablakcsere (`Ctrl-W x`, `Ctrl-W r`) után a másik ablak
  színezése néha a régi maradt. Most újra összeveti a két fájlt.
* A `:bd` után a megmaradó ablak a saját korábbi pufferére vált, mint a
  vimben: minden ablak külön jegyzi, melyik volt az előző puffere (`:b#`,
  `Ctrl-^`).
* Messzi ugrásnál (`G`, `gg`, keresés, `:123`) a kurzor sora az ablak
  közepére kerül, ahogy a vim teszi. Eddig a szélén maradt.
* Gyors gépelésnél (például `G` után azonnal `Ctrl-B`) a lapozás a régi
  képernyőhelyről indult, ezért rossz helyre vitt. Most mindig az aktuális
  helyről lapoz.
* Felülíró módban (`R`) az ALT + magánhangzó eddig beszúrta az ékezetes
  betűt. Most felülírja a kurzor alattit, a BACKSPACE visszaadja.
* Az `f` `t` `F` `T` után az ALT + magánhangzó eddig semmit nem talált.
  Most a magánhangzó bármelyik ékezetes alakjára ugrik (ó, ö, ő, Ó, Ö, Ő).
* Az `r` után az ALT, a kurzorbillentyűk és a funkcióbillentyűk eddig
  értelmetlen jelet írtak a szövegbe. Most nem csinálnak semmit.
* Két üzenet rövidebb lett, hogy elférjen a javítás: `E: too long` (túl
  hosszú makró) és `E: No memory` (nincs hely új puffernek).

### Újdonságok az 1.24-ben

* Kérésre: **az ablakok és a pufferek úgy működnek, mint a vimben.**
  Valódi vim 9.1-gyel vetettem össze minden lépést: melyik ablak hova
  kerül, hol marad a kurzor, mi történik bezáráskor.
  * `:diffsplit név` most egymás alá nyitja a fájlt (fent az új), ahogy a
    vim. Egymás mellé: `:vert diffsplit név`. A `:diffthis` meghagyja az
    ablakokat úgy, ahogy vannak (egymás alatt vagy mellett).
  * `:vertical parancs` (`:vert`): a parancs osztása egymás mellé kerül,
    például `:vert sp név`, `:vert new`, `:vert sb 2`.
  * Új pufferparancsok: `:sb N` (`:sbuffer`: osztás, fent az N. puffer),
    `:sbn` / `:sbp` (osztás, a következő / az előző puffer), `:bfirst`
    (`:br`) és `:blast`: az első / az utolsó puffer, `:hide`: az ablak
    bezárása, a puffer megmarad.
  * `Ctrl-W h` `j` `k` `l` (és a nyilak) most irány szerint lép: egymás
    alatti ablakoknál csak a `j` és a `k`, egymás mellettieknél csak a `h`
    és az `l` vált ablakot, mint a vimben. Új: `Ctrl-W t` / `b` (a felső
    vagy bal / az alsó vagy jobb ablak), `Ctrl-W x` (a két ablak tartalmat
    cserél, a kurzor a helyén marad), `Ctrl-W r` (csere, a kurzor megy az
    ablakával), `Ctrl-W H` `L` (egymás mellé, az aktív ablak balra /
    jobbra), `Ctrl-W K` `J` (egymás alá, az aktív fent / lent), `Ctrl-W ^`
    (osztás a másik, alternatív pufferrel). A `Ctrl` változatok is mennek
    (`Ctrl-W Ctrl-X` stb.).
  * `:bd`: ha két ablak van, és az egyik a bezárt puffert mutatja, az az
    ablak bezárul (mint a vimben), a másik marad.
* **Javítás:** a `:diffthis` és a `:diffsplit` az 1.21 óta rosszul
  működött: a bal oldal `@` jeleket és rossz nevet mutatott, és nem volt
  színezés. Az ok egy változó, ami az 1.21-ben kikerült a pufferenként
  külön tárolt adatok közül. Visszakerült, a különbségek újra színezve
  látszanak, egymás alatt és egymás mellett is.
* **Indítási védelem.** Ritkán, BASIC-ből indítva, az EXOS egy rossz
  pillanatban jövő megszakítás miatt fekete képernyővel megállhatott. Az
  `EPVI.COM` elején most egy kis rendszerbővítő ezt megakadályozza
  (ugyanaz, mint az EPDIAG 1.2.5-ben, EXOS 2.0-tól 2.4-ig). EXOS 2.0
  alatt az EPVI 256 KB-tól eddig nem kapott billentyűt (ott nincs
  `USER_ISR`); most ott is működik.
* `:eptest`: az EPSUITE telepítő ezzel ellenőrzi, hogy az EPVI elindul. A
  program jelez a telepítőnek, és rögtön kilép; semmit nem ír.
* Korlát (mint eddig): legfeljebb két ablak lehet (a harmadik osztásra
  `E36: Not enough room`), és az ablakok magassága nem állítható (egymás
  alatt 11 és 11 sor). Az új ablak- és pufferparancsok 256 KB-tól
  működnek; 128 KB-on a régiek maradnak (`:sp`, `:vs`, `Ctrl-W w j k`, `:b`,
  `:bn`, `:bp`, `:bd`).

### Újdonságok az 1.23-ban

* Kérésre: **bárhonnan indítható.** Ha az EPVI egy másik partíción van
  (például `Q:\BIN\EPVI.COM`), és te az `F:`-en állsz, az `epvi` parancs
  az EPBASH-ból ugyanúgy elindítja, és a beállításaidat is megtalálja: az
  `EPVI.RC`-t előbb az aktuális mappában keresi (ahogy eddig), és ha ott
  nincs, akkor az `EPVI.COM` mellett. Így a program minden fájlja
  maradhat egy helyen, például a `Q:\BIN`-ben. (Az EPVI a saját helyét az
  EPBASH-tól tudja meg; BASIC-ből indítva csak az aktuális mappát nézi.)
* A fájlnevek az aktuális mappához képest értendők, mint eddig: az
  `epvi level.txt` és a `:w uj.txt` oda ír, ahol állsz. Teljes útvonallal
  (`epvi f:/proba.txt`, `:w f:\munka\level.txt`) a megadott helyre kerül a
  fájl. A `/` jelet az EPVI `\`-re cseréli, mert az EXDOS csak ezt ismeri;
  kis- és nagybetű egyaránt jó.
* **Hiányzó mappa.** Ha a mentés olyan mappába menne, ami nincs, az EPVI
  megkérdezi: `No such folder: f:\munka. Create it? (y/n)`. Az `y`
  létrehozza az összes hiányzó szintet, és elmenti a fájlt; minden más
  billentyűre nem ír semmit, a szöveg megmarad. Ehhez legalább 256 KB
  memória kell (128 KB-on csak a hibaüzenet jön).
* A kézikönyv első fejezete most a telepítés (az EPSUITE telepítővel, kézzel,
  emulátorban), utána jön a gyors kezdés.

### Újdonság az 1.22-ben

* Kérésre: **fordítás egy paranccsal.** A `:run!` ugyanúgy menti a fájlt
  és átadja az EPBASH-nak, mint a `:run`, de egy `.bas` programot nem a
  BASIC-ben indít el, hanem a shell `basc` parancsával gyors `.COM`
  programmá fordítja (a `.bas` mellé, ugyanazzal a névvel), és rögtön
  futtatja. Utána egy billentyűre visszajössz az EPVI-be. Fordítási hibánál
  az EPVI a hibás sorra áll, a hiba a státuszsorban látszik. Eddig ehhez a
  `bash.rc`-be `BASRUN=basc` kellett, és akkor a `:run` is mindig fordított;
  most a kettő egymás mellett van: `:run` a BASIC-ben, `:run!` lefordítva.
* Kell hozzá az EPBASH 1.27 vagy újabb, és legalább 256 KB memória (a
  fordítónak).

### Javítások az 1.21.2-ben

Kérésre mélyteszt a teljes csomagon (EPBASH, EPSUITE, EPZ80, EPBA, EPVI).
Az EPVI-ben elsősorban az 1.21 és az 1.21.1 új részeit (ékezetek, gyors
betöltés és mentés, joystick) próbáltam végig, és ez derült ki:

* Javítás (súlyos, az 1.21 óta): 256 KB-tól a `:s` gyors útja egy rossz
  kiegészítő részt hívott. Kis fájlon ez véletlenül nem okozott gondot,
  de egy 60 KB-os fájlon a `:%s/e/E/g` lefagyasztotta a programot. Most a
  helyes részt hívja, így a `:s` újra a gyors úton fut (60 KB-on a
  `:%s/e/E/g` 14 másodperc, mint az 1.20-ban).
* Javítás: a 63 KB-nál nagyobb, ékezetes fájl részekben (`:part`) eddig
  nyers bájtokként jelent meg (az á két furcsa jelként), és az `x` csak az
  egyik bájtját törölte, ettől a fájl elromlott. Most a részek is
  ékezetesen töltődnek be, és mentéskor az ékezetes betűk UTF-8 kódolással
  kerülnek vissza.
* Új: a parancssorban (`:`, `/`, `?`) is lehet ékezetes betűt gépelni,
  ugyanúgy ALT + magánhangzóval, mint beszúró módban. Így működik például
  a `:%s/ő/ö/g` és a `/kör` is.
* Új: a `~`, `g~`, `gU`, `gu` és vizuális módban a `U`, `u`, `~` az
  ékezetes betűket is váltja (á ↔ Á, ő ↔ Ő), mint a vim.
* A 128 KB-os működés nem változott. Ellenőrzés: a 21 tesztsor 128, 256,
  512 és 1024 KB-on, német gépen is; az 1028 esetes vim-összevetés; 56
  fájl betöltése és mentése bájtra ugyanaz, mint az 1.20.5-ben; a
  joystick minden iránya; az ékezetes gépelés SD kártyás gépen.

### Gyorsítás és javítás az 1.21.1-ben

* Kérésre: gyorsabb betöltés és mentés. Az 1.21 ékezetkezelése bájtonként
  külön lépésben dolgozott, ettől a betöltés majdnem kétszer olyan lassú
  lett. Most egyetlen ciklus ellenőrzi az ékezeteket és teszi a szöveget a
  pufferbe, a mentés pedig darabonként, táblázatból alakítja vissza a
  betűket. Mérés emulátorban, 1 MB-on, egy 60 KB-os fájllal:

  | | 1.20.5 | 1.21 | 1.21.1 |
  |---|---|---|---|
  | betöltés, ékezet nélkül | 4,1 s | 7,3 s | 4,1 s |
  | betöltés, sok ékezettel | 4,0 s | 8,2 s | 4,3 s |
  | mentés, ékezet nélkül | 5,9 s | 6,2 s | 2,8 s |
  | mentés, sok ékezettel | 5,8 s | 10 s | 3,1 s |

  A betöltés idejének közel a fele maga az EXOS fájlolvasása, ezen az EPVI
  nem tud változtatni. Valódi gépen, SD kártyáról az EXOS része más lehet.
* Javítás: ha egy ékezetes UTF-8 fájlban később egy szokatlan bájt jött
  (vezérlőkód vagy más kódolású betű), az 1.21 onnan a fájlt bájtonként
  kezelte, a már beolvasott ékezetes betűk viszont mentéskor egy bájtként
  kerültek vissza. Most ilyenkor az ékezetes betűk UTF-8 kódolással
  kerülnek vissza, a szokatlan bájtok pedig változatlanul.
* A gyors ciklusok és az UTF-8 kód egy harmadik kiegészítő részbe kerültek
  (az `EPVI.COM` végén, a súgószegmens szabad részébe töltődik), mert a
  többi helyen már nem volt hely. Ez is 256 KB-tól működik, 128 KB-on
  minden a régi.
* Ellenőrzés: 56 különböző fájl (ékezetes, bináris, Latin-2, csak LF
  sorvégű, ékezet a 256 bájtos blokkok határán, 100 KB-os) betöltve és
  elmentve bájtra ugyanazt adja, mint az 1.20.5.

### Újdonságok az 1.21-ben

* Kérésre: az **ékezetes betűk**. Az EPINFO exportja és a Linuxon írt
  szövegek UTF-8 kódolásúak, eddig az EPVI ezeket két furcsa jelként
  mutatta. Most a kilenc magyar kisbetű és a kilenc nagybetű (á é í ó ö ő
  ú ü ű, Á É Í Ó Ö Ő Ú Ü Ű) a helyén látszik, és mentéskor ugyanúgy UTF-8
  kódolással kerül vissza a fájlba, tehát a fájl Linuxon is jó marad.
  Részletek: „Ékezetes betűk” rész.
* **Gépelés:** beszúró módban ALT + magánhangzó, ugyanúgy, mint az EPBASH
  szerkesztőiben. Ugyanazt a billentyűt újra nyomva a következő változat
  jön, a sor végén a nagybetűk: ALT+o: ó, ö, ő, Ó, Ö, Ő.
* Kérésre: a **külső joystickok** (a gép hátulján lévő két csatlakozó)
  is működnek, az EPBASH 1.24.1-gyel azonos kiosztással: az irányok a
  nyilak, a gomb elengedve ENTER, a gomb + fel / le lapoz. Részletek:
  „Külső joystick” rész. A gép beépített botkormánya eddig is a nyilakkal
  volt azonos.
* Mindkettő 256 KB-tól működik (a bővítő kódban van).

### Változás az 1.20.5-ben

* Kérésre: az Enterprise 128-on minden program ugyanúgy mutassa a
  23h kódot, ahogy a gép betűkészlete, tehát az angol és a magyar gépen
  `£`-ként. Az 1.19.1 óta az EPVI ezt `#`-ként rajzolta, most ismét a gép
  saját jelét használja (a német gépen ez `#`). A SHIFT+3 ugyanezt a kódot
  írja be, a `#`-et használó vim parancsok (`#` keresés, `:b#`, `:e #`) a
  `£` billentyűvel ugyanúgy működnek. Linuxon a bájt `#`-ként látszik.

### Gyorsítás az 1.20.4-ben

* Induláskor az EPVI kiírja a képernyőre a 32–255 kódú karaktereket, hogy
  kiolvassa a gép betűkészletét (így a német és a többi nemzeti EXOS
  betűi is jók). Eddig ez 224 külön EXOS hívás volt, most egyetlen
  blokkírás. Emulátorban, 512 KB-on a `epvi fájl` parancstól a kész
  képernyőig 3,6 helyett 3,4 másodperc. (Az EPBASH szál mérése alapján.)

### Javítás az 1.20.3-ban

* Ha a `:tree` panel vagy két egymás melletti ablak volt nyitva, a `:help`
  bezárása (ESC) után a bal oldali ablakban a súgó szövege maradt, amíg
  az ablak tartalma nem változott. Most ESC után az egész képernyő
  újrarajzolódik. (Az általános bemutatóvideó felvételekor derült ki.)

### Javítás az 1.20.2-ben

* Az 1.20.1 vastagítása után a D bal sarkai eltűntek, így O-nak, a C
  pedig €-nak látszott. Most az a betű, amelynek belseje a vastagítástól
  bezárulna vagy egy képpontnyira szűkülne (D, B, O, C, A, R, 0, 8 és
  hasonlók), a kiemelt szóban is rendes alakjában marad. A többi betű
  (például L, E, J, N, Z, T) vastag. (Az EPZ80 szál vette észre.)

### Javítás az 1.20.1-ben

* A szintaxiskiemelés vastag betűi közül a szűk belsejű betűk (D, B, O,
  0, 8) tömör négyzetnek látszottak, így például a `DB` két üres
  négyzet volt. A vastagítás most a betű belsejében két képpontnyi rést
  meghagy. (Az EPZ80 szál vette észre a videója felvételekor.) A kézikönyv
  régebbi képein még a korábbi vastag betűk látszanak.

### Újdonságok az 1.20-ban

Gyorsítás nagy fájlokra, a funkciók nem változtak. Egy 60 KB-os,
1341 soros fájlon mérve, 1 MB-os gépen, az emulátorban, a parancs
elküldésétől a kép elkészültéig:

| Művelet | 1.19.2 | 1.20 |
|---|---|---|
| `:%s/e/E/g` (7040 csere) | 42 s | 14 s |
| `:%s/nick/NICK/g` (812 csere) | 13 s | 8 s |
| `:%>` (minden sor beljebb) | 21 s | 9 s |
| `:g/nick/d` (600 sor törlése) | 26 s | 20 s |
| `:v/nick/d` | 29 s | 23 s |
| hiányzó szöveg keresése (`/zzqq`) | 3,2 s | 1,3 s |

* **Csere soronként.** 256 KB-tól a `:s` egy sor összes cseréjét előbb
  összegyűjti, és a sort egy lépésben írja át (egy beszúrás és egy törlés),
  nem találatonként. A nagy fájlban ugyanis minden szerkesztés a szöveg
  egy részének mozgatásával jár. A jelek (`ma`, `'a`) a helyükön maradnak,
  a visszavonás (`u`) és az újra (`Ctrl-R`) ugyanúgy működik. A `:s///c`,
  `:s///n` és a `\1`–`\9` csoportos csere a régi úton megy.
* **Sorok végére ugrás blokkokban.** A sor végét (`$`, `A`, `o`, `:>`,
  `:<`, `:g` és sok más parancs belül) egy gyors gépi utasítás keresi meg,
  nem karakterenként lépve. Ettől lett kétszer gyorsabb a `:>`.
* **Keresés a szöveg mozgatása nélkül.** A nagy fájl két szegmense látszik
  egyszerre a memóriában. Eddig a keresés a látott részt a fájlon végig
  tolta, majd vissza. Most a többi szegmenst csak beolvassa, és a kurzor
  csak a találathoz ugrik. Egyszerű szövegnél a teljes egyezést is ott
  nézi meg, így akkor sem kell a szöveget mozgatni, ha az első betű
  gyakori.
* **Javítás: betelt memória csere közben.** Ha a csereszöveg nem fért el,
  az eddigi változatok a talált szöveget mégis törölték (például
  `:%s/e/&&&&/g` után „Line” helyett „Lin” maradt), egy másik esetben a
  csere nem ért véget. Most a csere ott megáll, a már kész sorok
  maradnak, a többi sor változatlan, és semmi nem vész el.
* 128 KB-on a csere és a keresés ugyanolyan gyors, mint eddig (ott nincs
  bővítő szegmens), a memória betelésének javítása ott is megvan.
* Ellenőrzés: az 1018 esetes vim-összevetés 128 és 1024 KB-on ugyanazt
  adja, mint az 1.19.2, a 21 funkcióteszt hibátlan. A cserét 20 féle
  `:s` parancson (`&`, `^`, `$`, üres találat, tartomány, jelek,
  visszavonás) a 12 KB-os és a 60 KB-os fájlon is összevetettük az előző
  változattal, a keresést 16 esetben (előre, hátra, körbe, kis- és
  nagybetű, regex).

### Javítás az 1.19.2-ben

* Ha az EPVI nem találta az `EPVI.COM` végén lévő bővítő kódot (például
  mert más néven vagy olyan útvonalról indult, amit nem ismer), az 1.19 és
  az 1.19.1 az első képernyőrajzolásnál összeomlott. Az 1.19-es gyors
  rajzolás ugyanis akkor is a bővítő szegmensbe ugrott, ha az üres maradt.
  Most ilyenkor a régi rajzolás fut, és a program a bővített funkciók nélkül
  működik, mint korábban. (Az EPBASH szál vette észre a shellből indítva.)
* A német géppel kapcsolatos tudnivalók külön fejezetbe kerültek
  (8. fejezet, „Német Enterprise 128”): mivel próbáltuk, a jelek a képernyőn,
  jel- és billentyűtáblázat, Z és Y, a programban eltérő billentyűk.
* A kézikönyv új első fejezete a gyors kezdés: nyolc lépésben, képekkel
  végigvezet a legfontosabb funkciókon (gépelés, javítás, sor törlése és
  beillesztése, keresés, csere, mentés, két fájl egymás mellett). A
  tartalomjegyzékben oldalszámok vannak, és a címre vagy az oldalszámra
  kattintva a PDF odaugrik.
* Új fejezet a többfájlos projektekről (5. fejezet, „Többfájlos
  projektek”): mire jó a `PROJECT.PRJ`, hogyan kell megírni, fordítás és
  futtatás bármelyik fájlból, hiba egy másik fájlban (`:cl`, `:cn`), `gf`,
  `:tree`, `:debug`, `asm -r` a shellben, egy háromfájlos példán, tíz
  képpel.
* Új fejezet: „Hibakeresés: BASIC és gépi kód együtt” (6. fejezet). Egy
  `.bas` fájlban a `:debug` BASIC soron az EPBA-t, `CODE` vagy `USR` soron
  az EPZ80-at indítja, és a változók, az `USR` értéke és a memória
  oda-vissza velük megy. Egy kétrutinos példán, 15 képpel. Az EPVI-ben
  ehhez nem kellett új kód; az EPBASH 1.19 (benne az EPBA 1.0) kell hozzá.

### Javítás az 1.19.1-ben

* **Német gépen olvasható a forráskód.** Az EPVI a betűket induláskor a
  gép saját betűkészletéből veszi át. A német gépen ebben a `@ [ \ ] { | } ~`
  helyén `§ Ä Ö Ü ä ö ü ß` van, így a kapcsos és szögletes zárójel, a
  visszaper és a cső umlautnak látszott. Mostantól ezt a tíz jelet
  (`#`, `@`, `[`, `\`, `]`, a fordított aposztróf, `{`, `|`, `}`, `~`) az EPVI a saját, angol alakjával rajzolja,
  minden gépen. Az angol gépen ez annyit jelent, hogy a `#` végre `#`,
  nem `£`.
* Kipróbálva a német gépek ep128emu-beli ROM-jaival: EXOS 2.1 + BRD
  bővítő (128 KB), EXOS 2.3.2 + BRD (256 KB), német EXOS 2.4 (1 MB), lemezről
  is (német EXDOS). A billentyűzet a német kiosztás szerint működik, és
  minden jel begépelhető (lásd 8. fejezet, „Német Enterprise 128”). A funkciótesztek
  és a vim-összevetés (1018 eset) német billentyűzettel ugyanazt adják, mint
  az angol gépen.
* A program működése egyébként nem változott.

### Újdonságok az 1.19-ben

Gyorsítás, a funkciók nem változtak. Az emulátorban mérve, egy billentyű
leütésétől a képernyő elkészültéig (a billentyű beolvasása maga kb. 80 ms):

| Művelet | 1.18.1 | 1.19 |
|---|---|---|
| egy karakter beírása vagy `x` (szöveg) | 280 ms | 140 ms |
| ugyanez assembly forrásban (kiemeléssel) | 380 ms | 220 ms |
| `j` a képernyő alján (szöveg / assembly) | 300 / 380 ms | 140 / 200 ms |
| `Ctrl-F` (szöveg / assembly) | 540 / 600 ms | 320 / 340 ms |
| `:%s/beta/BETA/g` egy 12 KB-os fájlon (188 csere) | 3,4 s | 1,9 s |
| hiányzó szöveg keresése 30 KB-ban | 1,6 s | 1,0 s |

* A sorok kirajzolása (256 KB-tól) a bővítő kódban egy gyors ciklussal
  történik, a szintaxiskiemelés csak a sor szövegét nézi végig, a sor végi
  üres részt nem.
* A képernyőre (256 KB-tól) egy sornak csak a megváltozott része kerül ki:
  egy leütésnél általában csak a sor vége és a státuszsor egy darabja.
* A program csak akkor kérdezi meg az EXOS-t, hogy jött-e billentyű, ha
  közben megszakítás volt (egy megszakítás-számlálóval, az EXOS
  `USER_ISR` változóján át). Az EXOS hívás lassú, eddig soronként egyszer
  és a kurzor minden lépésénél megtörtént. Kilépéskor a számláló kikapcsol.
* A `:s` a csereszöveget egy darabban illeszti be, ha nincs benne `&` vagy
  `\`. A keresés az első betűt gyors gépi utasítással (`cpir`) keresi.
* Gyorsabb a sor elejének keresése visszafelé (kurzormozgás, görgetés).
* Javítva: tördelt sorok (`:set wrap`) és sorszámok mellett az első sor
  néha szám nélkül jelent meg, ha az előző kép utolsó sora tördelt volt.
* 128 KB-on a két rajzolási gyorsítás nincs meg (azok kódja a bővítő
  szegmensekben van), a többi ott is működik.
* Ellenőrzés: véletlen billentyűsorozatoknál minden képernyőkép bitre
  azonos az 1.18.1-esével (128, 256 és 1024 KB-on, EXDOS lemezről is).

### Változás az 1.18.1-ben

* A README és a kézikönyv elején (a kézikönyvben a függelékben) rövid
  táblázat sorolja fel verziónként a funkciókat, az 1.0-tól.
  A program működése nem változott.

### Újdonságok az 1.18-ban

* **Súgó a kurzor alatt (`K`):** egy Z80 utasításon (`ldir`, `djnz`...)
  megmutatja az utasítás alakjait, hatását és a flageket, az `EXOS n` sor
  számán az EXOS hívás regisztereit (0-34), egy port számán (`out
  (0B4h),a`) a port bitjeit (Nick 80h-83h, Dave A0h-BFh). A leírás a
  képernyő alján, kék sávban látszik, egy billentyű eltünteti. 256 KB-tól.
  Lásd „Súgó a kurzor alatt (`K`)” a Programozás részben.
* Helycsinálás: a bővítő kód egy második szegmenst kapott (szintén az
  `EPVI.COM` végén), a fájlfa is oda költözött. A fájlfa egy könyvtárból
  most 200 nevet mutat (eddig 109-et).

### Változás az 1.17.1-ben

* A fájlfa panel keskenyebb: 23 oszlopos, a mellette lévő fájl 56 oszlopot
  kap (eddig 39 és 40). A sima `:vs` és a diff továbbra is fele-fele
  osztja a képernyőt.

### Újdonságok az 1.17-ben

* **Fájlfa panel** (mint az nvim-tree): a `:tree` a bal oldalon megnyitja a
  könyvtár tartalmát, a jobb ablakban marad a fájl. `Ctrl-W Ctrl-W` lép át
  a panelre és vissza. Könyvtáron az ENTER kibontja (újabb ENTER
  becsukja), fájlon az ENTER a jobb ablakban megnyitja, a legfelső soron
  egy könyvtárral feljebb lép. Újabb `:tree` bezárja. Lemez kell hozzá
  (EXDOS), 256 KB-tól. Lásd a „Fájlfa panel” részt.
* A hibalista (`:cn` és társai) a fájlnévben a `/` jelet `\`-re cseréli,
  így egy `F:/DEMO/RUTINOK.ASM` alakú `ERRORS.ERR` sor is megnyílik
  (az EXDOS csak a `\` jelet érti).

### Újdonságok az 1.16-ban

Az új funkciók 256 KB-tól működnek, mint az 1.15 újdonságai.

* **Nagy fájlok részekben:** a 63 KB-nál nagyobb fájl (a memória
  határáig, 1,6 MB-on kb. 1,4 MB) kb. 24 KB-os részekre bomlik, sorhatáron.
  A pufferben egyszerre egy rész van, a `:part N`, `:part +`, `:part -` vált
  közöttük, a `:part` megmondja, hol tartunk (`part 2/5, lines 632-1262 of
  2600`). A `:w` (és a `:wq`, `:x`, `ZZ`, `:sav`) az egész fájlt menti.
  Lásd a „Nagy fájlok részekben” részt.
* **Ismétlésszám a reguláris kifejezésben:** `\{n,m}`, `\{n}`, `\{n,}`,
  `\{,m}`, `\{}` (például `/[0-9]\{4}`, `:%s/ \{2,}/ /g`). A `\{-n,m}`
  (a vim lusta alakja) itt mohó.
* **Többfájlos projekt** (az EPBASH 1.15 `PROJECT.PRJ` szabálya szerint):
  az `ERRORS.ERR`-t a `:cn` és társai az aktuális fájl könyvtárában, ha ott
  nincs, egy szinttel feljebb keresik, így egy alkönyvtárban lévő `.inc`
  fájlból is működnek, és átlépnek a hibás fájlba. A `:run` és a `:debug`
  `.inc` fájlból is elküldi a fájlt a shellnek (a projektet az EPBASH
  keresi meg).
* **`gf`:** megnyitja a kurzor alatti fájlnevet: egy `INCLUDE "rajz.inc"`
  sorban az idézőjelek közötti nevet, egy `PROJECT.PRJ` sorban a sor nevét,
  az aktuális fájl könyvtárához képest. Ha nincs ilyen fájl: `E447: Can't
  find file "..."`.
* Javítva: a `ZZ` a legutóbbi parancssori parancs argumentumát
  fájlnévnek vette (például egy `:part 2` után a `2` nevű fájlba mentett).
* Javítva: a `:s///g` egy üres találatot is cserélt közvetlenül egy találat
  után és a sor végén (a `:%s/x*/-/g` most ugyanazt adja, mint a vim).
* Javítva: gyors gépelésnél a keresés sorában (incsearch) elveszhettek
  billentyűk, ha a minta több karakterosztállyal (`[a-z][a-z]...`) kezdődött.

### Javítás az 1.15.1-ben

* Ha a `:run` után több fordítási hiba volt, az első `:cn` a második hiba
  helyett ezt írta: `E553: No more items` (az EPBASH szál találta).

### Újdonságok az 1.15-ben

Minden új funkció 256 KB-tól működik (a kódjuk az `EPVI.COM` végén van, és
induláskor egy saját szegmensbe töltődik; továbbra is egyetlen fájl kell).

* **Ugrás a definícióra:** `gd` / `gD` a kurzor alatti címke (assembly) vagy
  sorszám (BASIC, például a `GOSUB 100` számán) definíciójára ugrik, más
  szónál az első egész szavas előfordulásra. `gO`: a fájl címkéinek
  (BASIC-ben a `DEF` sorainak) listája élő szűréssel, ENTER odaugrik.
* **Hibalista** (`:cn` `:cp` `:cc` `:cl` `:cfirst` `:clast`): az EPBASH `asm`
  fordítója a `:run` után az `ERRORS.ERR` fájlba írja a hibákat, ezeken
  lehet végiglépkedni, akár több fájlon át.
* **BASIC:** `:renum [kezdet [lépés]]` újraszámozza a sorokat, a `GOTO`,
  `GOSUB`, `THEN`, `ELSE`, `RESTORE`, `RUN` számait is. Új sornál (ENTER,
  `o`, `O`) az EPVI magától sorszámot ír (`:autonumber off` kikapcsolja).
* **Kiemelés:** a kurzor alatti zárójel párja kiemelve látszik; új nyelvek:
  C (`.c`, `.h`) és EPBASH shell szkript (`.sh`); `:syntax off` / `:sy on`.
* **Swap fájl:** egy módosított fájl kb. 4 másodperc tétlenség után a
  `NÉV._KI` fájlba mentődik (például `PROBA._AS`). Mentéskor és kilépéskor
  törlődik. Ha egy fájl megnyitásakor ott maradt egy (áramszünet, lefagyás),
  az EPVI szól, és a `:recover` visszaolvassa. `:swapfile off` kikapcsolja.
* **Vizuális `.`:** a `.` egy vizuális művelet után ugyanannyi szövegre hat,
  mint a vimben (ugyanannyi sor, illetve karakter), nem a billentyűket
  ismétli.
* **Parancsrövidítések a vim szerint:** minden ex parancs annyi betűvel
  írható, amennyit a vim elfogad (`:wr`, `:sp`, `:bd`, `:reg`, `:noh` ...).
* Mélyteszt: a régi kb. 1000 vim-összehasonlító eset 128 KB-on és 1 MB-on,
  véletlen tesztek, EXDOS lemezkép és EPBASH shell. Javítva: a gépelés közben
  futó incsearch elveszíthetett billentyűket; a live grep egy üres találatnál
  (például `^`) az egész sort kiemelte.
* Színes számok (a vim szerint) nem lesznek: mind a négy palettapár és minden
  szabad karakterkód foglalt.

### Újdonságok az 1.14-ben

* **Szintaxiskiemelés** BASIC (`.bas`) és Z80 assembly (`.asm`, `.z80`,
  `.s`, `.inc`) forrásokhoz, 256 KB-tól: a kulcsszavak vastag betűsek, a
  megjegyzések színesek. Lásd a 4. fejezet „Szintaxiskiemelés” részét.
* A `~` sorok színe világosabb kék lett (ugyanez a megjegyzések színe), a
  kurzor és a `~` sorok palettapárt cseréltek.

### Javítások az 1.13.1-ben

* Mélyteszt az új parancsokra: a teljes kör (EPVI `:run` → fordítás →
  futtatás vagy hibás sor üzenettel → EPVI; `:debug` → EPZ80 léptetés → E
  gomb → EPVI a végrehajtott sorban) az EPBASH 1.12 próbaváltozatával és az
  EPZ80-nal végigpróbálva, plusz a régi tesztsorok és egy új fuzz kör.
* Shell nélkül a `:run` és a `:debug` már nem menti el a fájlt, csak kiírja:
  `E: needs EPBASH` (eddig előbb mentett).
* A `:de` és a `:del` (a `:delete` rövidítései, mint a vimben) eddig
  ismeretlen parancsot adtak.

### Újdonságok az 1.13-ban

* **Assembler program fordítása, futtatása és léptetése az EPVI-ből:** a
  `:run` egy `.asm` (`.z80`, `.s`) fájlt az EPBASH `asm` parancsával
  lefordít és futtat, hibánál a hibás soron nyit vissza, a hibaüzenettel a
  státuszsorban. Az új `:debug` (`:deb`) a forrást az EPZ80 oktató és
  debugger programba tölti léptetéshez, onnan kilépve vissza az EPVI-be.
  Mindkettőhöz az EPBASH 1.12 kell. Lásd a 4. fejezet `:run` részét.
* A kézikönyvben új fejezet: „Programírás: EPVI, shell és EPZ80 együtt”,
  egy teljes példával (ugyanez az EPBASH és az EPZ80 kézikönyvében is).
* Új `:echo szöveg` (`:ec`): a szöveget a státuszsorba írja.
* Shell nélkül a hibaüzenet most `E: needs EPBASH` (a `:debug`-nál is).

### Újdonságok az 1.12.1-ben

* **PDF kézikönyv:** a `docs.sh` most egy teljes kézikönyvet is készít
  (`epvi_kezikonyv.pdf`, kb. 36 oldal): első lépések, az összes funkció a
  használattal, 26 képernyőkép, tudnivalók, változások. Lásd a 7. fejezet
  végét.
* Mélyteszt: újabb kb. 300 véletlen és 110 célzott próba a vim 9.1-gyel
  összevetve (behajtás, `:s///c`, előzmények, nagy ugrások). Javítások:
  * Gyors gépelésnél egy nagy ugrás (`33G`, `:33`, `32j`) utáni görgetés
    közben leütött billentyűk elveszhettek (például a gyorsan begépelt
    `33Gxx` csak egy karaktert törölt). Ez a hiba a korábbi verziókban is
    megvolt.
  * `V` + `c` (`Vjc`) a sorokat soros szövegként teszi a regiszterbe, mint a
    `cc` (eddig karakteresként, és a `p` a sor közepére tette be).
  * `s`, `S`, `C` egy becsukott behajtáson az egész behajtott részt cseréli,
    mint a vimben (eddig kinyitotta, és csak egy sort cserélt).
  * `zf` után az `F` mozgás (`zfFe`) is működik (eddig `zfzf`-ként egy sort
    hajtott be).
  * Egy tartomány a fájl vége után (`:2,9d` egy 5 soros fájlban, `:m 99`)
    hibaüzenetet ad (`E16: Invalid range`), mint a vimben; eddig a fájl
    végéig dolgozott. A `:99` (ugrás) továbbra is az utolsó sorra visz.
  * A kurzor egy soros vizuális másolás (`Vjy`, `Vwy`) után a kijelölés
    első sorának elejére áll, mint a vimben (256 KB-tól).
  * Egy `:s///c`, ahol minden találatot kihagytunk (`n`, `q`), nem ír
    „Pattern not found” hibát, és a kurzor az utolsó felkínált találaton
    marad, mint a vimben (256 KB-tól).
  * A `gu` / `gU` / `g~` akkor is ismételhető a `.`-tal, ha nem változtatott
    semmit (például `3gub` csupa kisbetűs szavakon, utána `.`).
  * A `g~^` egy behúzott sor első nem üres karakterén nem vált kis- és
    nagybetűt (eddig az első betűt átváltotta).

### Újdonságok az 1.12-ben

* **`:run`: a BASIC-program futtatása közvetlenül az EPVI-ből** (az EPBASH
  1.11-es vagy újabb shell-lel). Írd meg a programot az EPVI-ben sorszámokkal (például
  `PROG.BAS`), és add ki a `:run` parancsot. Az EPVI elmenti a fájlt, ha
  módosult, kilép, és a shell elindítja vele az IS-BASIC-et, és begépeli a
  `RUN "PROG.BAS"` parancsot. Nem kell előtte külön elindítani a BASIC-et.
  A program lefutása után a BASIC-ben maradsz, hogy lásd az eredményt:
  * **`:epvi`** visszavisz az EPVI-be, ugyanazzal a fájllal, ugyanarra a
    sorra, ahol a `:run` előtt álltál;
  * **`:bash`** a shellbe visz vissza (vagy az `mc`-be).
  Részletek a 4. fejezetben, az ex parancsoknál.

### Újdonságok az 1.11-ben

Négy új funkció (256 KB memóriától, mint a diff és a `:sort`):

* **Parancssori előzmények:** a `:` és a `/` `?` sorban a fel / le nyíl az
  előző / következő parancsot, illetve keresést hozza vissza. Ha már van
  valami beírva, csak az ezzel kezdődőek jönnek (mint a vimben: `:s` + fel
  = az utolsó `:s...` parancs). Az egyforma sorok közül csak a legutóbbi
  marad meg; típusonként 16 sor.
* **`:s///c`:** csere megerősítéssel. A program minden találatnál megáll
  (`replace with ... (y/n/a/q/l)?`): `y` csere, `n` kihagyás, `a` ez és az
  összes többi, `q` vagy ESC vége, `l` ez az utolsó. A `g`, `i`, `I`
  jelzőkkel együtt is megy: `:%s/foo/bar/gc`.
* **incsearch:** a `/` és `?` minta gépelése közben a kurzor már a
  következő találatra ugrik, és a kiemelés mutatja a többit. ESC-re minden
  visszaáll (kurzor, nézet, az előző minta). Kb. 32 KB-nál nagyobb
  pufferben kikapcsol (ott túl lassú volna).
* **Behajtás (folding):** `zf` + mozgás (`zfj`, `zf2j`, `zfG`)
  vagy vizuális módban `zf` behajtja a sorokat; `zo` / `zc` / `za` kinyitja /
  becsukja / átváltja, `zR` / `zM` mindet kinyitja / becsukja, `zd` / `zE`
  törli. A becsukott rész egy sor: `+--  5 lines: szöveg-----`. Részletek a 4.
  fejezetben.

Hely kellett hozzájuk, ezért átrendeztem a memóriát: a diff, a `:sort` és az
új funkciók kódja saját szegmensben fut, az egyszer futó indító kód a
regiszterek helyén, a szómozgások (`w b e W B E`) a súgó szegmensében.
128 KB-on a regiszterek helye ezért kb. 5,4 KB helyett kb. 3,7 KB, nagy
gépeken viszont a diff 69 helyett 426 eltérő blokkot és 100 helyett 400
módosított sort jelöl.

Mélyteszt: 318 új, a vim 9.1-gyel összevetett próba (`test/vdiff/c29.txt`)
és egy véletlen tesztelő (`tools/fuzz.py`, véletlen vim-parancssorok az
EPVI-ben és a vimben). A javított hibák:

* A három régi eltérés a vimtől megszűnt: a `;` és `,` a `t` / `T` után
  átlépi a szomszédos találatot; Replace módban (`R`) a visszatörlés
  visszahozza az eredeti betűket (a beszúrás elé is, sor elején az előző
  sorba lép); a `2D` és a `d` több soron át a vim szabálya szerint lesz
  soros.
* `3Rab` (számlálós Replace), a `.` a számlálóval együtt ismétel (`3x`, `3ia`,
  `3Rab` után `.`).
* Keresés operátorral: `d/minta`, `c?x`, `y/x`; `50%` (a fájl adott
  százalékára); számlálós szövegobjektumok: `3aw`, `2ip`, `2i(`, `d2a"`; a
  `daB` blokkon kívül a következő blokkot veszi (vim 9.1).
* `*` és `#` szóválasztása (mint a vimben); `3ge`, `d$` és `dw` üres
  soron, `}` számlálóval, `ch` a sor elején, `V3>` és `3>` a vizuális
  módban, `v$` a sorvéget is kijelöli, `g~` / `gu` / `gU` utáni kurzor,
  `V` + `U` felfelé kijelölve, `p` / `P` több soros szöveggel (a kurzor az
  elejére áll), `-` és `+` a fájl szélén, `b` a fájl elején, jelek törölt
  sorokban, `:g` találat nélkül a kurzort nem mozdítja.
* Billentyűvesztés: hosszabb `gU`, vizuális `r`, számlálós beszúrás és
  kiemelés közben sem vész el leütés. A kiemelés hosszú mintánál (például
  `*` egy hosszú írásjelsoron) sokkal gyorsabb.
* Egy `3daW` bizonyos sorrendben összeomlást okozott (a súgó szegmenséből
  közvetlenül hívott kód). Ezt mostantól a fordítás ellenőrzi
  (`tools/segcheck.py`).

Ismert eltérés a vimtől: a vizuális műveletek `.` ismétlése a mozgást
ismétli meg (például `V3e` után `ro` és `.`), nem ugyanannyi sort, mint a vim.

### Javítás az 1.10.2-ben

* Lemezen (EXDOS) új, még nem létező fájlt nem lehetett menteni: a `:e uj.txt`
  után a `:w` / `:wq` (és a `:w uj.txt` név nélküli pufferből) az
  `E: Channel exists` hibát adta. Az EXDOS a sikertelen megnyitás után nyitva
  hagyja a csatornát; az EPVI most mindig lezárja (mentésnél és
  betöltésnél is).

### Javítások az 1.10.1-ben

Alapos átnézés és több mint 100 új, a vimmel összevetett próba után:

* **Gyorsabb keresés** sima szövegre (nincs benne `\ . * [ ~ ^ $`): a
  program a szöveget helyben veti össze a mintával, nem a regex motorral.
  Egy 60 KB-os fájlban a 700. sorig keresés kb. 2,5 s helyett kb. 1 s.
* **Visszavonás után a kurzor a módosított sorra áll**, mint a vimben. Eddig a
  `:s`, `:d`, `:g`, `:m`, `dG` visszavonása után a parancs előtti helyen
  maradt (és utána egy `:s` vagy `x` rossz soron dolgozott).
* `3dw`, `d3w`, `3cw`, `3yw` és társaik több soron át is jók. Eddig az első
  sor végén megálltak (a vim szabálya: csak akkor áll meg a sor végén, ha az
  utolsó átlépett szó a sor végén van).
* `viw` / `vaw` a vizuális módban: lassú gépelésnél a `viw` is `aw`-ként
  működött (a szó utáni szóközt is kijelölte).
* `@@` úgy, hogy még nem volt `@`: hibaüzenet (eddig az `"a` regisztert
  futtatta).
* `:t` (`:co`) nagy fájlban: ha a másolat már nem fér el (63 KB), a szöveg
  nem változik, csak hibaüzenet jön (eddig egy félbevágott sort is
  bemásolt).
* A súgó szövege tömörebben van tárolva (ez adott helyet a javításoknak).

Ismert eltérések a vimtől, amelyek még maradtak: a `;` és a `,` a `t` / `T`
után nem lép át a szomszédos találaton; a Replace módban (`R`) a
visszatörlés nem hozza vissza az eredeti betűket; a `2D` nem lesz soros
törlés.

### Újdonságok az 1.10-ben

* **Csoportok a reguláris kifejezésben:** `\( \)` csoport, `\|` vagy, `\1`–`\9`
  a csoport szövege még egyszer (a mintában és a `:s` új szövegében is,
  `\0` = az egész találat). Ismétlés a csoport után is: `\(ab\)*`, `\(ab\)\+`,
  `\(ab\)\=`. Például `:%s/\(\w\+\) \(\w\+\)/\2 \1/` (két szó cseréje),
  `/alma\|körte`, `:%s/\(al\|ep\)\(\w\)/\2\1/g`. A vimmel összevetett 20
  próbán ugyanazt adja.
* A `:s` új szövegében a `&` (és a csoportok) hosszú találatnál is a teljes
  szöveget adják (eddig legfeljebb 127 karaktert).
* Gyorsabb keresés és kiemelés olyan mintánál, amely nem sima betűvel kezdődik
  (például `[oe][ni]`, `\w\+`, `\(a\|b\)`): a program előre kiszámolja, mely
  karakterrel kezdődhet a találat. Egy 12 KB-os fájlon a `:%s/[oe][ni]/X/g`
  az 1.9-ben kb. 17 s volt, most kb. 13 s.
* Az ára: 128 KB-on a regiszterekre kb. 5,4 KB jut (eddig 5,7 KB).

### Újdonságok az 1.9-ben

* **Törlési regiszterek, mint a vimben:** a soros és a nagy (több soros
  vagy `%`, `(`, `)`, `` ` ``, `/`, `?`, `n`, `N`, `{`, `}` mozgású) törlések
  a `"1`-be kerülnek, a régebbiek tovább csúsznak `"2`…`"9`-be. A soron
  belüli kis törlések a `"-`-be kerülnek. `"1p`, `"3p`, `:reg` mutatja őket.
* **Hexa számok a `Ctrl-A` / `Ctrl-X`-nél:** `0x1f` → `0x20`, a jegyek
  száma és a kis- vagy nagybetű megmarad (`0x00FF` → `0x0100`), 16 bites.
* **`:g` + `:normal`:** `:g/minta/normal A;`, `:v/x/norm I# `,
  `:10,40g/exos/normal 0dwx`: a billentyűk a minta minden találati során
  lefutnak.
* Az egyszerre nyitható pufferek száma 32 lett (eddig 64), a diff legfeljebb
  69 eltérő blokkot és 100 módosított sort jelöl külön, és 128 KB-on a
  regiszterekre kb. 5,7 KB jut. Ez adta a helyet az új funkcióknak.

### Újdonságok az 1.8-ban

* **Ugráslista:** `Ctrl-O` visszalép az előző nagy ugrás (`G`, `gg`,
  keresés, `%`, `:5` ...) előtti helyre, többször is, `Ctrl-I` (vagy TAB)
  előre. Pufferenként az utolsó 10 helyet jegyzi meg.
* **Tabulátor-beállítások:** `:set ts=4` (tabulátorszélesség: 1, 2, 4, 8
  vagy 16), `:set sw=4` (a `>>`, `<<`, `Ctrl-T` behúzása, 1–16), `:set et`
  (szóközök a TAB helyett).
* **Indítófájl:** az `EPVI.RC` sorai induláskor `:` parancsként lefutnak,
  például `set nu ts=4 sw=4 et`.
* **`:sort`** a vim jelzőivel: `!` fordítva, `i` kis- és nagybetű nélkül,
  `u` az ismétlődő sorok nélkül, `n` szám szerint (256 KB-tól).
* **Lemezes fájlnevek a TAB-kiegészítésben:** `:e he` TAB → `:e HELLO.C`,
  könyvtárral is (`:e A:\SUB\` TAB). Az EXDOS `DIR` parancsát használja.
* A diff rövidebb listákkal dolgozik (több hely jutott az új parancsoknak):
  legfeljebb 96 eltérő blokkot és 160 módosított sort jelöl külön.

### Újdonságok az 1.7-ben

* **Függőleges osztás:** `:vs név` (`:vsplit`), `:vnew`, `Ctrl-W v`. A két
  ablak egymás mellett van (39 és 40 oszlop), köztük egy `|` vonal. Az
  ablakok között `Ctrl-W h` / `Ctrl-W l` (vagy bal / jobb nyíl) vált.
* **Két fájl összevetése (diff), a vimdiff mintájára:** `:diffsplit név`
  megnyitja a fájlt a bal oldalon, és összeveti a jobb oldalival. Két nyitott
  ablaknál `:diffthis` ugyanezt teszi. A különbségek jelölve vannak, a két
  ablak együtt görög, `]c` / `[c` a következő / előző eltérésre ugrik, `do`
  átveszi a másik oldal változatát, `dp` átadja a magáét. Részletek lent, a
  „Két fájl összevetése (diff)” részben. 256 KB memóriától működik.
* A `:` parancsok neve most 10 betűig lehet hosszú (`:diffupdate`).

### Javítás az 1.6.1-ben

* Az 1.5-ben és az 1.6-ban nem látszott a kijelölés (`v`, `V`, `Ctrl-V`) és a
  keresési találatok kiemelése (hlsearch) rossz helyen jelent meg. Javítva.

### Újdonságok az 1.6-ban

* **Nagy fájlok:** egy pufferbe most legfeljebb kb. **63 KB** (65 280 bájt)
  szöveg fér, eddig 31 KB. Ehhez 256 KB memória kell; 128 KB-on marad a 25 KB.
  A nagy fájl szövege 3–4 szegmensben van. Egyszerre ebből 32 KB látszik a
  kurzor körül (az 1–2. lapon), ez az „ablak” magától követi a kurzort. A
  többi részt minden parancs eléri: mozgás, `G`, keresés előre és hátra,
  `n`/`N`, `:s`, `:g`, `:t`, `:m`, törlés, másolás, beillesztés, visszavonás,
  mentés, live grep, `Ctrl-N`, két ablak, pufferváltás.
* Gyorsabb a `{` és a `}`, valamint a bekezdés-objektum (`ip`, `ap`) nagy
  fájlon. Gyorsabb a visszafelé keresés (`?`, `N`) is.
* Hosszú műveletek (nagy törlés, beillesztés, `G`) közben a program
  gyakrabban olvassa a billentyűzetet, így kevésbé vesznek el a közben
  leütött billentyűk.
* Javítva: a live grep listájában az 1.5 óta nem látszott a talált sorok
  szövege, csak a fájl neve és a sor száma.
* Javítva: az `ap` a szöveg végén lévő bekezdésnél az előtte álló üres
  sorokat is törli, ahogy a vim.

### Újdonságok az 1.5-ben

Az első lépés a nagy fájlok felé.

* Több memóriánál (256 KB-tól) a visszavonási napló saját, 16 KB-os
  szegmenst kap. Így egy pufferbe kb. **31 KB** szöveg fér (eddig 25 KB), és
  nagyobb változtatások is visszavonhatók (például `dG` egy 12 KB-os fájlon).
* Több memóriánál a regiszterek is saját szegmenst kapnak: együtt **15 KB**
  (eddig 12 KB). 128 KB-on viszont csak kb. 7 KB jut nekik, mert a
  karakterkészlet és a képernyő másolata átkerült melléjük (a programkódnak
  kellett a hely).
* Ha egy parancs túl nagy a visszavonási naplóhoz, akkor egészében nem vonható
  vissza. Eddig ilyenkor félig visszavonható maradt, ami összekuszálta a
  szöveget.
* A `3dd` az utolsó soron nem csinál semmit, ahogy a vimben.

### Újdonságok az 1.4-ben

Ez a kiadás főleg hibajavítás: az EPVI-t ugyanazokkal a billentyűkkel
lefuttattam, mint a valódi vim 9.1-et, és összevetettem a mentett fájlokat
(kb. 130 eset).

* Új: `:norm[al] billentyűk`: normál módú parancsok a tartomány minden során,
  például `:%norm A;`.
* Új: számláló a beszúrásnál: `3ia` ESC → `aaa`, `2o` szöveg ESC két sort ír.
* Új: `:s///n` csak megszámolja a találatokat.
* Javítva: a `3@a` csak egyszer futott le, ha a makró törölt (`x`, `dw`).
* Javítva: beszúrás közben a `Ctrl-U` a vimhez hasonlóan először csak a most
  beírt szöveget törli.
* Javítva: blokkos `A` a `$` után minden sor végéhez fűz, kipótlás nélkül.
* Javítva: üres puffer mentésekor üres fájl lesz (nem egy üres sor).
* Gyorsabb: a `:s` és a `:g` nagy fájlon 4–8-szor, a `*`, a keresés, a `dG`,
  a `d}` és a nagy törlések 3–5-ször gyorsabbak.
* Ha egy törlés nagyobb a visszavonási naplónál, az `u` ezt jelzi:
  `Older changes lost: undo log full`.

### Újdonságok az 1.3-ban

* Regiszterek: `"a`–`"z`, `"A` hozzáfűz, `"0` másolás, `"1` törlés, `"_`,
  `:reg`. A makrók is a regiszterekben vannak.
* Reguláris kifejezések a keresésben, a `:s`-ben és a `:g`-ben.
* A keresés találatai kiemelve látszanak (hlsearch), `:noh` elrejti.
* Live grep (mint a Telescope-ban): `\g` vagy `:grep`, gépelés közben keres
  az összes nyitott pufferben.
* Blokkos vizuális mód: `Ctrl-V`.
* Szókiegészítés beszúrás közben: `Ctrl-N` / `Ctrl-P`.
* Sortördelés: `:set wrap`.
* TAB-kiegészítés a parancssorban.

## 1. Indítás

### Valódi gépen (SD kártya, lemez)

Másold az `EPVI.COM` fájlt a kártyára, majd BASIC-ből add ki ezt:

    LOAD "EPVI.COM"

Fájlnevet indításkor nem lehet megadni, ezért a fájlt a programon belül nyisd meg:

    :e LEVEL.TXT

A név elejét elég beírni, a TAB kiegészíti a lemez fájljaiból (`:e LE` TAB).

**Verziószám.** Az EPBASH-ból (1.32-től) az `epvi -v` vagy `epvi --version`
csak kiírja a verziószámot (például `1.23`), és a promptnál maradsz; az
EPVI el sem indul. A teljes azonosító (build, git) az EPVI státuszsorában
látszik induláskor.

**Indítófájl.** Ha az aktuális mappában vagy az `EPVI.COM` mellett (például
`Q:\BIN`) van `EPVI.RC` nevű szövegfájl, a sorai induláskor `:` parancsként lefutnak
(a kettőspont nem kell; a `"`-vel kezdődő sor megjegyzés). Például:

    " az én beállításaim
    set nu ts=4 sw=4 et
    set ic scs

Ha az alapértelmezett eszköz a kazetta, az indítófájlt nem keresi.

Új fájlnál kezdj el írni, majd mentsd el: `:w LEVEL.TXT`. Kilépés: `:q`, vagy
mentéssel együtt `:wq` vagy `ZZ`. Kilépéskor visszakerülsz a BASIC-be.

### Emulátorban (ep128emu)

Csak az `EPVI.COM` kell, a README és a bundle nem.

1. Másold egy saját mappába, például `~/ep128emu/games/epvi/`. Ide tedd a
   szerkeszteni kívánt szövegfájlokat is.
2. Indítsd az emulátort erre a mappára: `ep128 ~/ep128emu/games/epvi`
3. BASIC-ben: `LOAD "FILE:EPVI.COM"`

Az emulátorban mindig írd a fájlnév elé, hogy `FILE:`, például
`:e FILE:proba.txt` vagy `:w FILE:proba.txt`. Enélkül az alapértelmezett
eszközt, a kazettát használná a gép. A valódi gépen az SD kártyáról ez az
előtag nem kell.

### Német gépen

A német Enterprise 128-on is ugyanúgy fut; a tudnivalók a 8. fejezetben
(„Német Enterprise 128”) vannak.

### Memória

128 KB-os gépen fut, és minden szabad memóriát kihasznál. Egy puffer
(megnyitott fájl) egy vagy két 16 KB-os szegmenst kap a szövegnek. Ha van elég
szabad memória (256 KB-tól), a visszavonási napló egy saját szegmenst kap
(16 KB), és ha a szöveg nem fér el két szegmensben, a puffer egy harmadik,
majd egy negyedik szegmenst is kap: így legfeljebb kb. 63 KB szöveget tárol.
Különben a napló a szöveg szegmenseiben van (6 KB, illetve 3 KB), és a puffer
kettővel kb. 25 KB, eggyel kb. 12 KB szöveget tárol.

* **256 KB-tól** fut a diff, a `:sort`, a `:s///c`, a parancssori előzmények,
  az incsearch, a behajtás, a szintaxiskiemelés és az 1.15 újdonságai (`gd`,
  hibalista, BASIC sorszámok, swap fájl, vizuális `.`) és az 1.16 újdonságai
  (nagy fájlok részekben, `\{n,m}`, `gf`), az 1.17 fájlfája és az 1.18 `K` súgója: a kódjuk saját
  szegmenseket kap. 128 KB-on ezek
  ezt írják: `E: needs 256 KB or more` (az előzmények és az incsearch
  egyszerűen nincsenek).
* **128 KB:** az első fájl két szegmenst kap. Egy második fájlnak a program
  szükség esetén elvesz egy szegmenst egy kisebb (12 KB alatti) puffertől.
  Így két-három kisebb fájl lehet nyitva egyszerre.
* **Több memória:** annyi puffer lehet nyitva, amennyi belefér, legfeljebb
  32. Egy 60 KB-os fájl 5 szegmenst használ (4 a szöveg, 1 a napló), egy
  31 KB-os 3-at. Egy 1 MB-os gépen kb. 11, egy 1,6 MB-os gépen kb. 18
  darab 60 KB-os fájl lehet nyitva, kisebbekből több. Már 256 KB-on is
  elfér egy 60 KB-os fájl. Ha elfogy a memória, az új puffer napló szegmens
  nélkül indul.
* Egy nagy (3–4 szegmenses) pufferből egyszerre 32 KB látszik az 1–2. lapon,
  a kurzor előtt és után legalább 6 KB. Ez a munkában nem érezhető: ha a
  kurzor távolabb megy, a program átkapcsolja a lapokat. A szöveg távoli
  részeit a keresés és a többi parancs is eléri.
* Ha egy egyszegmenses puffer megtelik, és van szabad szegmens, a program
  magától hozzáad egy másodikat.

## 2. A képernyő

24 sor szöveg és egy státuszsor (osztott képernyőnél lásd az Ablakok
részt). A státuszsor részei:

* **Bal oldalt** az üzenetek. Ha nincs üzenet, a mód látszik (`-- INSERT --`,
  `-- VISUAL --`, `-- VISUAL BLOCK --`, `recording @a`). Normál módban itt
  van a **build azonosító** is, például `EPVI 1.5  build 30  git 1a2b3c4`: a verzió, a build száma (a git
  commitok száma) és a commit rövid azonosítója. Ha a forrás a commit óta
  változott, `+` jel áll a végén. Induláskor ugyanez látszik, a `:help`
  emlékeztetővel.
* **A 47. oszloptól** a fájl neve, és `[+]`, ha módosult.
* **A 69. oszloptól** a kurzor helye: `sor,oszlop`.

A szöveg alatti üres sorokat `~` jelzi. A hosszú sorok alapból vízszintesen
görgetnek. `:set wrap` mellett a sor a következő képernyősorokban folytatódik
(a sorszám csak az első darab előtt áll). A `:set nu` sorszámokat mutat.

![Sortördelés sorszámokkal](kepek/wrap.png)

## 3. Módok

| Mód | Belépés | Kilépés |
|---|---|---|
| Normál | induláskor, illetve ESC | |
| Beszúró | `i a I A o O gi s S c C` | ESC |
| Felülíró | `R` | ESC |
| Vizuális (karakter / sor / blokk) | `v` / `V` / `Ctrl-V`, `gv` | ESC, vagy újra `v` / `V` / `Ctrl-V` |
| Live grep | `\g`, `:grep` | ENTER a találatra ugrik, ESC vissza |
| Parancssor | `:` `/` `?` | ENTER végrehajtja, ESC elveti |

![Vizuális mód](kepek/visual.png)

## 4. Teljes funkciólista

A legtöbb parancs elé számláló írható, például `3j`, `5x`, `2dd`, `4p`, `3.`
vagy `10G`.

### Mozgás

| Billentyű | Hatás |
|---|---|
| `h j k l`, nyilak | balra, le, fel, jobbra |
| SPACE / ERASE | jobbra / balra |
| `w b e` | következő szó eleje, előző szó eleje, szó vége |
| `W B E` | ugyanez „nagy szavakkal” (szóköz határolja őket) |
| `ge` `gE` | az előző szó vége |
| CTRL+bal / jobb | szavanként |
| `0` vagy SHIFT+bal | a sor eleje |
| `^` | az első nem üres karakter |
| `$` vagy SHIFT+jobb | a sor vége |
| `g_` | az utolsó nem üres karakter |
| `5\|` | az 5. oszlop |
| `+` ENTER / `-` | a következő / előző sor első nem üres karaktere |
| `_` | a sor első nem üres karaktere (számlálóval lejjebb) |
| `gg` / `G` / `5G` / `:5` | első sor / utolsó sor / 5. sor |
| `H M L` | a képernyő teteje, közepe, alja |
| `f F t T` + karakter | karakterre ugrás a sorban (`t`/`T`: elé) |
| `;` `,` | az előző `f/t` ismétlése előre / visszafelé |
| `{` `}` | előző / következő bekezdés |
| `%` | a zárójel párja: `( ) [ ] { }` |
| `gd` `gD` | a kurzor alatti szó definíciója (256 KB-tól, lásd Programozás) |
| `gf` | a kurzor alatti fájlnév (`INCLUDE "x.inc"`) megnyitása (256 KB-tól, lásd Programozás) |
| `K` | súgó a kurzor alatti Z80 utasításhoz, EXOS híváshoz vagy porthoz (256 KB-tól, lásd Programozás) |
| `gO` | a címkék listája élő szűréssel (256 KB-tól, lásd Programozás) |
| `` `a `` / `'a` | ugrás az `a` jelre / a sorára |
| ` `` ` / `''` | vissza oda, ahonnan az utolsó nagy ugrás indult |
| `Ctrl-O` / `Ctrl-I` (TAB) | vissza / előre az ugráslistában (az utolsó 10 nagy ugrás, pufferenként) |

### Görgetés

| Billentyű | Hatás |
|---|---|
| `Ctrl-F` / `Ctrl-B`, SHIFT+le / fel | egy oldal előre / hátra |
| `Ctrl-D` / `Ctrl-U`, CTRL+le / fel | fél oldal |
| `Ctrl-E` / `Ctrl-Y` | a szöveg egy sorral fel / le |
| `zt` `zz` `zb` | a kurzor sora felülre / középre / alulra |
| `z ENTER` `z.` `z-` | ugyanez, a sor első nem üres karakterére |
| `Ctrl-L` | újrarajzolás |

### Beszúrás

| Billentyű | Hatás |
|---|---|
| `i` / `a` | beszúrás a kurzor elé / mögé |
| `I` / `A` | a sor elejére / végére |
| `o` / `O` | új sor alá / fölé |
| `gi` | beszúrás ott, ahol legutóbb kiléptél a beszúró módból |
| `R` | felülíró mód |

Számlálóval a beírt szöveg többször kerül be: `3ia` ESC → `aaa`, `5A-` ESC,
`2o` szöveg ESC (két új sor).

Beszúró módban ezek működnek:

| Billentyű | Hatás |
|---|---|
| ERASE / DEL | törlés balra / jobbra (sor elején összefűz) |
| nyilak | mozgás |
| TAB, ENTER | tabulátor, új sor (`:set ai` esetén behúzással) |
| `Ctrl-W` | a kurzor előtti szó törlése |
| `Ctrl-U` | a sorban most beírt szöveg törlése; ha nincs ilyen, törlés a sor elejéig (a sor elején összefűz) |
| `Ctrl-T` / `Ctrl-D` | a sor behúzása / a behúzás csökkentése |
| `Ctrl-R "` / `Ctrl-R a` | a névtelen / az `a` regiszter tartalmának beszúrása |
| ALT + magánhangzó | ékezetes betű (ismételve a következő: ó, ö, ő, majd a nagybetűk), lásd az „Ékezetes betűk” részt |
| `Ctrl-N` / `Ctrl-P` | szókiegészítés: a kurzor előtti szókezdet folytatása a szövegben előre / hátra talált szavakkal. Újabb `Ctrl-N` / `Ctrl-P`: a következő jelölt, a végén visszaáll az eredeti. |
| ESC | vissza normál módba |

### Szerkesztés

| Billentyű | Hatás |
|---|---|
| `x` / DEL / `X` | karakter törlése a kurzornál / előtte |
| `D` / `C` | törlés / csere a sor végéig |
| `s` / `S` | karakter / egész sor cseréje |
| `r` + karakter | a karakter(ek) felülírása (`3rx`) |
| `J` / `gJ` | sorok összefűzése szóközzel / szóköz nélkül |
| `~` | kis- és nagybetű váltása |
| `Ctrl-A` / `Ctrl-X` | a kurzornál vagy utána álló szám növelése / csökkentése (`10 Ctrl-A`); a `0x1f` alakú hexa számot hexában számolja, 16 biten |
| `p` / `P` | beillesztés a kurzor után / elé (soros szövegnél alá / fölé, blokknál blokként) |
| `"a` + parancs | a parancs az `a` regisztert használja: `"ayy`, `"ap`, `"Ayy` (hozzáfűz), `"_dd` |
| `yy` `Y` | sor másolása |
| `dd` / `cc` | sor törlése / cseréje |
| `>>` / `<<` | sor behúzása / a behúzás csökkentése |
| `guu` `gUU` `g~~` | a sor kisbetűsre / nagybetűsre / váltás |
| `u` / `Ctrl-R` | visszavonás / újra |
| `.` | az utolsó változtatás ismétlése (számlálóval: `3.`) |
| `ga` | a kurzor alatti karakter kódja (decimálisan és hexában) |
| `Ctrl-G` | fájl infó: név, sorok, bájtok |

### Operátorok

Az operátor után mozgás vagy szövegobjektum jön: `dw`, `d$`, `c3w`, `y2j`,
`dG`, `>}`, `gUiw`, `di(`, `ca"`, `yap`. Ha kétszer nyomod meg, az egész sorra
hat (`dd`, `3yy`, `gUU`).

| Operátor | Hatás |
|---|---|
| `d` | törlés (a regiszterbe kerül) |
| `c` | csere: törlés, majd beszúró mód |
| `y` | másolás a regiszterbe |
| `>` / `<` | behúzás / a behúzás csökkentése (soronként) |
| `gu` / `gU` / `g~` | kisbetűsre / nagybetűsre / váltás |

### Szövegobjektumok

Operátor után vagy vizuális módban: `i` = belső rész, `a` = a határolókkal
(szavaknál a szóközzel) együtt.

| Objektum | Mit jelöl |
|---|---|
| `iw` `aw` / `iW` `aW` | szó / nagy szó |
| `i"` `a"`, `i'` `a'`, ``i` `` ``a` `` | idézőjelek közti szöveg a sorban |
| `i(` `a(` `ib` `ab` | kerek zárójel |
| `i{` `a{` `iB` `aB` | kapcsos zárójel. Ha a zárójelek külön sorban állnak, `i{` a köztük lévő sorokat jelöli. |
| `i[` `a[`, `i<` `a<` | szögletes és hegyes zárójel |
| `ip` `ap` | bekezdés (`ap` a mögötte álló üres sorokkal) |

### Vizuális mód

`v` karakterenként, `V` soronként jelöl, `gv` visszahozza az előző
kijelölést. A kijelölés kék alapon fehérrel látszik. Mozgással, számlálóval
és szövegobjektummal (`viw`, `vi{`) bővíthető, az `o` a másik végére ugrik.

| Billentyű | Hatás a kijelölésen |
|---|---|
| `d` `x` DEL | törlés |
| `X` `D` | a sorok törlése |
| `y` / `Y` | másolás / a sorok másolása |
| `c` `s` / `C` `S` `R` | csere / a sorok cseréje |
| `>` `<` | behúzás / a behúzás csökkentése |
| `~` `u` `U` | váltás / kisbetű / nagybetű |
| `J` | a sorok összefűzése |
| `r` + karakter | minden karakter felülírása |
| `p` `P` | a kijelölés cseréje a regiszter tartalmára |
| `:` | ex parancs a kijelölt sorokra (például `:s/a/b/g`) |

**Ismétlés `.`-tal** (256 KB-tól, mint a vimben): egy vizuális művelet
után a `.` ugyanannyi szövegre hat a kurzortól: `V`-nél ugyanannyi sorra,
egy soron belüli `v`-nél ugyanannyi karakterre, több soros `v`-nél ugyanannyi
sorra, az utolsóban ugyanaddig az oszlopig; ha a kijelölés a sor végéig
tartott (`v$`), most is a sor végéig. Például `Vjd` után a `.` megint két
sort töröl. Blokkos kijelölésnél és 128 KB-on a `.` a billentyűket ismétli.

**Blokkos vizuális mód.** A `Ctrl-V` egy téglalapot jelöl ki: a sorok a
kezdőpont és a kurzor sora között, az oszlopok a két oszlop között (a
tabulátor szélességét is figyelembe veszi). A téglalap kék alapon látszik.

| Billentyű | Hatás a blokkon |
|---|---|
| `d` `x` DEL | a blokk törlése (a regiszterbe blokként kerül) |
| `y` | a blokk másolása |
| `c` `s` | a blokk cseréje: törlés, majd beszúrás az első sorba; ESC után a beírt szöveg minden sorba bekerül |
| `I` | beszúrás a blokk elé minden sorban (a rövidebb sorok kimaradnak) |
| `A` | hozzáfűzés a blokk mögé minden sorban (a rövid sorokat szóközzel kipótolja). Ha a kijelölés `$`-ral ért a sor végére, minden sor saját végéhez fűz. |
| `r` + karakter | a blokk minden karakterének felülírása |
| más (`>` `<` `J` `:` `~` ...) | az egész sorokra hat, mint a `V` |

A blokkos regisztert a `p` / `P` blokként illeszti be: a sorai a kurzor
oszlopában (`p`: utána) egymás alatti sorokba kerülnek, a rövid sorokat
szóközzel kipótolja, a fájl végén új sorokat kezd.

![Blokkos kijelölés](kepek/block.png)

### Keresés

| Billentyű | Hatás |
|---|---|
| `/minta` / `?minta` | keresés előre / hátra (a fájl végén körbefordul) |
| `n` / `N` | következő / előző találat |
| `*` / `#` | a kurzor alatti szó keresése egész szóként, előre / hátra (a gépen a `#` a `£` billentyű) |
| fel / le nyíl a `/` sorban | az előző / következő keresés (előzmények, 256 KB) |
| `:noh` | a találatok kiemelésének elrejtése a következő keresésig |
| `\g` / `:grep [minta]` | live grep, lásd lent |

A minta reguláris kifejezés (a vim „magic” alakja), ugyanígy a `:s` és a `:g`
mintája is:

| Jel | Jelentés |
|---|---|
| `.` | bármely karakter |
| `[abc]` `[a-z]` `[^x]` | karakterosztály / kizárás |
| `*` `\+` `\=` `\?` | az előző elem 0 vagy több / 1 vagy több / 0 vagy 1 példánya |
| `\{n,m}` `\{n}` `\{n,}` `\{,m}` `\{}` | az előző elem n–m / pontosan n / legalább n / legfeljebb m / akárhány példánya (256 KB-tól; csoport után nem) |
| `^` `$` | a sor eleje / vége |
| `\<` `\>` | a szó eleje / vége |
| `\d` `\D` | számjegy / nem számjegy |
| `\s` `\S` | szóköz vagy tabulátor / más |
| `\w` `\W` | szókarakter (betű, szám, `_`) / más |
| `\a` `\A` `\l` `\u` | betű / nem betű / kisbetű / nagybetű |
| `\t` | tabulátor |
| `\(` … `\)` | csoport; utána is állhat `*` `\+` `\=` |
| `\|` | vagy: `alma\|körte`, `\(a\|e\)t` |
| `\1` … `\9` | az 1.–9. csoport szövege még egyszer (`\(\w\)\1` = dupla betű) |
| `\.` `\*` `\[` `\\` ... | maga a karakter |

Például: `/^\s*#`, `:%s/\<foo\>/bar/g`, `:g/^$/d`, `/x\d\+`. Egy találat
egy soron belül marad. `:set ic` esetén nem számít a kis- és nagybetű, `:set
scs` mellett viszont mégis számít, ha a minta nagybetűt tartalmaz.

**incsearch** (256 KB-tól): gépelés közben a kurzor a következő találatra
ugrik, ENTER-re ott marad, ESC-re minden visszaáll. Kb. 32 KB-nál nagyobb
pufferben és gyors gépelésnél (amíg leütés vár) kimarad.

A keresés operátor mozgása is lehet: `d/vége`, `c?x`, `y/minta` (a
találatig, a találat nélkül).

**Kiemelés.** Az utolsó keresés összes találata kék alapon látszik (mint a
neovimben, alapból be van kapcsolva). A `:noh` a következő keresésig elrejti,
a `:set nohls` kikapcsolja, a `:set hls` visszakapcsolja.

![Kiemelt találatok](kepek/hlsearch.png)

### Live grep

A Telescope `live_grep`-jéhez hasonló kereső: `\g` (a `\` a vim „leader”
billentyűje) vagy `:grep`. A legalsó sorba írd a mintát: gépelés közben az
összes nyitott pufferben keres, és felette listázza a találatokat
`név:sor: szöveg` alakban, a talált részt kiemelve. Előbb a mostani puffer
sorai jönnek, utána a többi pufferé. A cím sorában `3/12`: a kiválasztott és
az összes találat (`+`: van még).

| Billentyű | Hatás |
|---|---|
| betűk, ERASE, `Ctrl-U` | a minta írása, törlése, ürítése |
| le / fel, `Ctrl-N` / `Ctrl-P`, `Ctrl-J` / `Ctrl-K` | a kiválasztás mozgatása |
| ENTER | ugrás a kiválasztott sorra (más puffer esetén átvált rá) |
| ESC | vissza oda, ahonnan indultál |

A minta ugyanolyan reguláris kifejezés, mint a keresésnél, okos kis- és
nagybetűvel (kisbetűs minta mindenre illik). ENTER után ez lesz az utolsó
keresési minta, így az `n` / `N` folytatja. A `:grep szöveg` előre kitölti a
mintát. Soronként egy találat látszik, legfeljebb 36.

![Live grep](kepek/livegrep.png)

### Regiszterek

| Regiszter | Mit tárol |
|---|---|
| `""` (névtelen) | az utolsó másolás vagy törlés; a `p` alapból ezt teszi be |
| `"0` | az utolsó másolás (`y`) |
| `"1`–`"9` | a soros és a nagy törlések: `"1` a legutóbbi, a régebbiek `"2`…`"9`-be csúsznak |
| `"-` | az utolsó soron belüli kis törlés (`x`, `dw`, `cw` ...) |
| `"a`–`"z` | saját regiszterek; nagybetűvel (`"A`) hozzáfűz |
| `"_` | fekete lyuk: ami ide kerül, eltűnik (`"_dd`) |

Használat: `"ayy`, `"a3dd`, `"ap`, `"Ayw`, beszúrásnál `Ctrl-R a`, ex
parancsban `:d a`, `:y a`, `:pu a`. A `:reg` (`:di`) listázza a regisztereket.
A regiszterek együtt 15 KB-on osztoznak (128 KB-os gépen kb. 3,7 KB-on).

### Makrók

| Billentyű | Hatás |
|---|---|
| `qa` … `q` | a leütött billentyűk felvétele az `a` regiszterbe (`a`–`z`). A makró egy közönséges regiszter: `"ap` kiírja, átírás után `"ayy` (vagy `"ay$`) visszateszi. |
| `@a` | lejátszás, `3@a` háromszor |
| `@@` | az utolsó makró újra |
| `@:` | az utolsó ex parancssor újra |

A makró megáll, ha egy mozgás nem sikerül, például a fájl végén. Így a
`100@a` biztonságosan végigmehet a fájlon.

![Makró felvétele](kepek/rec.png)

### Jelek

| Billentyű | Hatás |
|---|---|
| `ma` | jel letétele (`a`–`z`) |
| `` `a `` / `'a` | ugrás a jelre / a sorára, operátorral is (`d'a`, ``y`a``) |
| `''` ` `` ` | vissza az utolsó nagy ugrás előtti helyre (`G`, `gg`, keresés, `%` ...) |
| `'<` `'>` | az utolsó vizuális kijelölés eleje és vége |
| `'.` | az utolsó változtatás helye |

A jelek szerkesztés közben a szöveggel együtt mozognak.

**Ugráslista.** Minden nagy ugrás (`G`, `gg`, `/` `?` `n` `N` `*` `#`, `%`,
`{` `}`, `H` `M` `L`, `'a`, `:5` ...), amely másik sorra visz, felírja a
kiinduló helyet. `Ctrl-O` visszafelé lépked ezeken (az első `Ctrl-O` a
mostani helyet is felírja, így `Ctrl-I` ide is visszahoz), `Ctrl-I` vagy a
TAB előre. Pufferenként az utolsó 10 hely marad meg; a helyek a szöveggel
együtt mozognak. A vimtől eltérően a lista nem visz át másik pufferbe.

### Ex parancsok (parancssor)

![Súgó 2. oldal](kepek/help2.png)

**Tartományok.** A legtöbb parancs elé tartomány írható:

| Tartomány | Jelentés |
|---|---|
| `5` / `.` / `$` | az 5. sor / a mostani sor / az utolsó sor |
| `1,10` | az 1–10. sor |
| `%` | az egész fájl |
| `'a,'b` | az `a` és a `b` jel közti sorok |
| `.,+3`  `$-2` | eltolás előre / hátra |
| (vizuális módból) | a kijelölt sorok |

**Sorok:**

| Parancs | Hatás |
|---|---|
| `:5` | az 5. sorra ugrik |
| `:d` / `:y` | a sorok törlése / másolása (`:1,5d`, `:%y`) |
| `:>` / `:<` | behúzás / a behúzás csökkentése |
| `:j` | sorok összefűzése |
| `:m 0` / `:m $` / `:m 'a` | a sorok áthelyezése a megadott sor alá (0 = a fájl elejére) |
| `:t $` / `:co 3` | a sorok másolása a megadott sor alá |
| `:pu` | a regiszter beillesztése a sor alá |
| `:k a` / `:mark a` | jel letétele a sorra |
| `:s/régi/új/[g][i][I][n][c]` | csere a soron vagy a tartományon. `g` = mind, `i` / `I` = a kis- és nagybetű nem számít / számít, `n` = nem cserél, csak megszámolja a találatokat, `c` = minden találatnál kérdez (256 KB): `y` csere, `n` kihagyás, `a` ez és a többi mind, `q` / ESC vége, `l` ez az utolsó. Az új szövegben `&` (vagy `\0`) a megtalált szöveg, `\1`–`\9` a minta csoportjai, a `\/` perjel. |
| `:%s/a/b/g` | csere az egész fájlban |
| `:&` / `:&&` | az utolsó csere ismétlése (`&&`: ugyanazokkal a jelzőkkel) |
| `&` / `g&` | normál módban: az utolsó csere a mostani soron / az egész fájlon |
| `:g/minta/parancs` | a parancs végrehajtása minden sorban, amelyben a minta szerepel, például `:g/TODO/d`, `:g/x/s/a/b/` |
| `:g!/minta/parancs`, `:v/minta/parancs` | ugyanez azokban a sorokban, amelyekben nem szerepel |
| `:sort` `:sor` | a sorok rendezése (alapból az egész fájl, tartománnyal csak azoké). `:sort!` fordított sorrend, `i` = a kis- és nagybetű nem számít, `u` = az egyforma sorokból csak az első marad, `n` = az első szám szerint (a szám nélküli sorok elöl). Több is megadható: `:sort! iu`. Az egyforma kulcsú sorok sorrendje megmarad. Legfeljebb 16 KB-nyi sor, 256 KB memóriától; 8 KB fölött nem vonható vissza. |
| `:norm billentyűk` `:normal` | a billentyűk végrehajtása normál módban a tartomány minden során (alapból a mostani sor), a kurzor a sor elején kezd. Például `:%norm A;`, `:5,9norm I// `, `:%norm 0x`. A végén egy ESC lezárja a félbemaradt beszúrást. A `:g`-vel együtt is működik: `:g/minta/normal A;`. |
| `:u` / `:red` | visszavonás / újra |

**Fájlok:**

| Parancs | Hatás |
|---|---|
| `:w` / `:w név` | mentés. Ha még nincs neve a puffernek, a név megmarad. Más névre mentve a puffer módosított marad. |
| `:2,4w név` | csak a 2–4. sort írja a `név` fájlba (1.24.1-től, mint a vim; 256 KB-tól). A puffer saját fájljába csak `!`-lel: `:2,4w!`, különben `E140: Use ! to write partial buffer`. |
| `:sav név` | mentés új néven, a puffer neve is ez lesz |
| `:up` | mentés, ha módosult |
| `:e név` / `:e!` | fájl megnyitása / a mentett változat visszatöltése |
| `:r név` | fájl beolvasása a kurzor sora alá |
| `:f név` | a puffer nevének megadása |
| `:wq` `:x` `ZZ` | mentés és kilépés (`:x` és `ZZ` csak akkor ment, ha módosult). Két ablaknál csak az ablak zárul be. |
| `:q` / `:q!` `ZQ` | kilépés / kilépés mentés nélkül. Ha egy másik puffer módosult, a `:q` nem lép ki (E162), a `:q!` igen. Két ablaknál a `:q` az ablakot zárja be. |
| `:wa` | minden módosított puffer mentése |
| `:qa` / `:qa!` | kilépés (ha valami nincs mentve, nem lép ki) / kilépés mentés nélkül |
| `:wqa` `:xa` | minden módosított puffer mentése és kilépés |
| `:run!` | `.bas` fájl: lefordítja az EPBASH `basc` parancsával, és futtatja a kész `.COM`-ot (EPBASH 1.27-től); utána vissza az EPVI-be, fordítási hibánál a hibás sorra |
| `:run` | program futtatása az EPBASH shell-lel: mentés (ha módosult), kilépés, a shell a kiterjesztés szerint dönt. `.bas`: elindítja az IS-BASIC-et és begépeli a `RUN "fájl"` parancsot; a BASIC-ben az `:epvi` hoz vissza az EPVI-be (ugyanaz a fájl, ugyanaz a sor), a `:bash` a shellbe. `.asm` `.z80` `.s`: a shell `asm` parancsa lefordítja és futtatja, utána vissza az EPVI-be; fordítási hibánál a hibás sorra, a hibaüzenet a státuszsorban. Lásd lent. |
| `:deb` `:debug` | Z80 assembler forrás betöltése az oktató és debugger programba (EPZ80) az EPBASH shell-lel, léptetve futtatáshoz; kilépéskor vissza az EPVI-be. Lásd lent. |
| `:ec szöveg` `:echo szöveg` | a szöveg kiírása a státuszsorba (a következő billentyűig marad; a shell így adja át a fordítási hibát) |
| `:h` `:help` | súgó, két oldal (bármely billentyű: következő oldal, ESC: vissza) |
| `:cn` `:cp` `:cc [n]` `:cl` `:cfir` `:cla` | hibalista (256 KB-tól): következő / előző / n. hiba, a lista, az első / utolsó hiba. Lásd Programozás. |
| `:renum [kezdet [lépés]]` `:ren` | BASIC sorok újraszámozása (alapból 100, 10). Lásd Programozás. |
| `:autonumber on\|off` `:auto` | BASIC: automatikus sorszám új sornál (alapból be) |
| `:syntax on\|off` `:sy` | szintaxiskiemelés be / ki |
| `:recover` `:rec` | a puffer visszaolvasása a swap fájlból |
| `:tree [könyvtár]` | fájlfa panel a bal oldalon / bezárása (lásd Fájlfa panel) |
| `:part [N \| + \| -]` | nagy fájl részei: hol tartunk / váltás (lásd Nagy fájlok részekben) |
| `:swapfile on\|off` `:sw` | swap fájl írása be / ki (alapból be) |

**BASIC-program futtatása (`:run`).** Az EPBASH (1.11-től) shellből indított EPVI-ben
működik (`epvi prog.bas`, vagy az `mc`-ből). A fájl az IS-BASIC szöveges
alakja: minden sor sorszámmal kezdődik, a sorvég CR LF (az EPVI megtartja a
megnyitott fájl sorvégét; új fájlnál a shell-lel készítsd, vagy nyiss meg
egy meglévő `.bas` fájlt). Lépések:

1. `:run`: ha a puffer módosult, az EPVI elmenti. Ha egy másik puffer
   nincs mentve, nem lép ki (E162), mint a `:q`.
2. Az EPVI kilép, a shell elindítja az IS-BASIC-et, és begépeli a
   `RUN "fájl"` parancsot. A program fut.
3. A végén a BASIC-ben vagy (a hibaüzenet is látszik, és a BASIC-ben akár
   tovább is dolgozhatsz). Az **`:epvi`** visszahozza az EPVI-t ugyanazzal a
   fájllal, a kurzor arra a sorra áll, ahol a `:run` előtt volt. A **`:bash`**
   a shellbe visz vissza.

Ha az EPVI-t nem a shell indította (például közvetlenül a BASIC-ből), a
`:run` ezt írja: `E: needs EPBASH`, és nem lép ki. Ilyenkor kilépés
után a BASIC-ben `LOAD "fájl"` és `RUN`. A shell 128 KB-on csak `BASHRET=1`
mellett tér vissza a programokból (lásd az EPBASH leírását). Egy név nélküli
pufferre a `:run` hibaüzenetet ad (E32), előbb mentsd el.

**Assembler program fordítása és futtatása (`:run`).** Ugyanígy működik
egy Z80 assembler forrásra (`.asm`, `.z80` vagy `.s` kiterjesztés). Ehhez az
EPBASH 1.12 vagy újabb kell, a fordítót (`asm`) a shell tartalmazza.

1. Írd meg a forrást az EPVI-ben (`epvi proba.asm` a shellből), és add ki a
   `:run` parancsot. Az EPVI elment és kilép.
2. A shell lefordítja (`asm -r proba.asm`). A kész program a forrás mellé
   kerül `.com` kiterjesztéssel (`proba.com`).
3. Ha a fordítás sikerült, a program rögtön elindul. A végén a shell
   visszahozza az EPVI-t ugyanazzal a fájllal, ugyanarra a sorra.
4. Ha hiba van, a program nem indul el. Az EPVI a hibás soron nyílik meg, a
   hibaüzenet a státuszsorban látszik (például `25: ismeretlen utasitas`),
   és a következő billentyűig ott marad. Javítsd, és újra `:run`.

**Léptetés az oktatóban és debuggerben (`:debug`, röviden `:deb`).** A
`:debug` ugyanúgy elment és kilép, de a shell az EPZ80 oktató és debugger
programot indítja el a forrással, a kurzor sorára állva. Ott a programot
utasításonként lehet léptetni, és látszanak a regiszterek, a jelzőbitek és
a memória (a használatot az EPZ80 kézikönyve írja le). Kilépéskor az EPZ80
visszaadja a sort, ahol tartottál (fordítási hibánál a hibás sort), és a
shell ott nyitja meg újra az EPVI-t. A teljes munkamenetet egy példán
(`docs/kozos.md`, „Programírás: EPVI, shell és EPZ80 együtt”) az EPVI
kézikönyvében külön fejezet mutatja be; ugyanez a fejezet az EPBASH és az
EPZ80 kézikönyvében is benne van.

Egy `.bas` fájlban a `:debug` BASIC soron az EPBA debuggert indítja, egy
`CODE` vagy `USR` soron a program a hívásig fut, és az EPZ80 nyílik meg a
gépi kóddal; az állapot oda-vissza velük megy. Ezt a 6. fejezet írja le
lépésenként, képekkel.

Shell nélkül a `:run` és a `:debug` is ezt írja: `E: needs EPBASH`, nem
ment és nem lép ki. A shell felé az EPVI ugyanazt az átadó helyet használja, mint a
BASIC-nél (`:run`: `RUNB`, `:debug`: `DBUG` jelölés, a fájl neve és a sor).

**Egyéb:**

| Parancs | Hatás |
|---|---|
| `:reg` `:di` | a regiszterek tartalma |
| `:grep [minta]` `:gr` | live grep |
| `:noh` | a keresési kiemelés elrejtése |

**Előzmények** (256 KB-tól). A `:` sorban a fel / le nyíl a korábbi
parancsokat hozza vissza, a `/` és `?` sorban a korábbi kereséseket
(típusonként a legutóbbi 16, egyforma sor csak egyszer). Ha már van valami
beírva, csak az ezzel kezdődőek jönnek: `:s` + fel = az utolsó `:s`
parancs.

**TAB-kiegészítés.** A parancssorban a TAB kiegészíti a kurzor előtti szót:
az első szónál a parancs nevét (`:wr` TAB → `:write`), a `:set` után az
opciót, egyébként előbb a nyitott pufferek nevét (`:e fi` TAB → `:e
file:b12.txt`), utána a lemez fájljait. Újabb TAB: a következő jelölt. A kis-
és nagybetű nem számít (`:e he` TAB → `:e HELLO.C`).

A lemezes nevekhez a program lefuttatja az EXDOS `DIR` parancsát, a
kimenetét egy ideiglenes `EPVI$DIR.TMP` fájlba írja abban a könyvtárban, és
abból olvassa a neveket; a fájlt a parancssor befejezésekor (ENTER vagy ESC)
törli. A szó könyvtárrésze számít: `:e B:` TAB a B: lemezt, `:e A:\SUB\` TAB
a SUB könyvtárat listázza. A könyvtárak neve után `\` áll, így tovább lehet
lépni befelé. A legelső TAB ezért egy pillanatig tart (lemezművelet). Csak
lemezes alapértelmezett eszközzel működik (az emulátor `FILE:` eszközén
nincs `DIR`).

A parancsok a vimhez hasonlóan rövidíthetők: minden parancs annyi betűvel
írható, amennyit a vim is elfogad (`:wr`, `:sp`, `:bn`, `:reg`, `:sor`,
`:noh`, `:rec`), a teljes név is működik. Például: `:write`, `:quit`, `:edit`, `:read`, `:delete`,
`:yank`, `:join`, `:move`, `:copy`, `:global`, `:vglobal`, `:substitute`,
`:put`, `:undo`, `:redo`, `:update`, `:saveas`, `:buffer`, `:buffers`,
`:files`, `:bnext`, `:bdelete`, `:split`, `:close`, `:only`, `:wall`,
`:qall`, `:exit`, `:noh`, `:nohlsearch`, `:registers`, `:display`, `:normal`.

### Pufferek

Minden megnyitott fájl egy puffer. A pufferek a háttérben megmaradnak a
módosításaikkal, a kurzor helyével, a jeleikkel és a visszavonási
naplójukkal együtt. A regiszter (vágólap) közös, így pufferek között is lehet
másolni: `yy`, `:b2`, `p`.

| Parancs | Hatás |
|---|---|
| `:e név` | a fájl megnyitása új pufferben. Ha már nyitva van, átvált rá. Az üres, névtelen puffert felhasználja. Ha nincs több memória, és a mostani puffer nem módosult, abba tölti. |
| `:e!` / `:e! név` | a mostani puffer újratöltése / felülírása egy másik fájllal |
| `:enew` | új, üres puffer |
| `:ls` `:buffers` `:files` | a pufferek listája: szám, `%` = a mostani, `£` = a másik (alternatív), `+` = módosult, név, sor |
| `:b N` / `:b név` | átváltás az N. pufferre / a megadott nevűre |
| `:bn` / `:bp` (`:bN`) | a következő / az előző puffer |
| `:bfirst` (`:br`) / `:blast` | az első / az utolsó puffer |
| `:sb N` / `:sbn` / `:sbp` | osztás: a felső ablakban az N. / a következő / az előző puffer (`:vert sb N`: egymás mellett) |
| `:hide` | az aktív ablak bezárása; a puffere megmarad |
| `:b#` `:e #` `Ctrl-^` | az előzőleg használt puffer |
| `:bd` / `:bd N` / `:bd!` | a mostani / az N. puffer bezárása (`!`: módosítva is). Ha két ablak van, és az egyik ezt a puffert mutatja, az az ablak is bezárul |

![Pufferlista](kepek/ls.png)

### Ablakok (osztott képernyő)

A képernyő két ablakra osztható, egymás alá (`:sp`) vagy egymás mellé
(`:vs`). Egymás alatt fent 11, lent 11 sor szöveg látszik; egymás mellett
mindkét ablakban 23 sor, a bal ablak 39, a jobb 40 oszlopos (a fájlfa panelnél 23 és 56), köztük egy `|`
vonal. Mindkét ablaknak saját státuszsora van (a fájl neve és a kurzor
helye). Az aktív ablak státuszsora kék. A legalsó sorban az üzenetek és a parancssor vannak.
A két ablak mutathat két különböző puffert, vagy ugyanazt két helyen: ilyenkor
a másik ablak is követi a változásokat.

| Parancs | Hatás |
|---|---|
| `:sp` / `:sp név` / `Ctrl-W s` | a képernyő kettéosztása (ugyanaz a puffer / a megadott fájl a felső ablakban) |
| `:new` / `Ctrl-W n` | kettéosztás, a felső ablakban új, üres puffer |
| `:vs` / `:vs név` / `Ctrl-W v` | függőleges osztás: két ablak egymás mellett (a megadott fájl a bal ablakban) |
| `:vnew` | függőleges osztás, a bal ablakban új, üres puffer |
| `:vert sp név` / `:vert new` | mint a `:sp` / `:new`, de egymás mellé (a `:vertical` bármelyik osztó parancs elé írható) |
| `Ctrl-W w` `Ctrl-W W` `Ctrl-W p` | átlépés a másik ablakba |
| `Ctrl-W j` / `Ctrl-W k` (vagy le / fel nyíl) | egymás alatti ablakoknál az alsó / a felső ablakba (egymás mellettieknél nem lép, mint a vimben) |
| `Ctrl-W h` / `Ctrl-W l` (vagy bal / jobb nyíl) | egymás melletti ablakoknál a bal / a jobb ablakba |
| `Ctrl-W t` / `Ctrl-W b` | a felső (bal) / az alsó (jobb) ablakba |
| `Ctrl-W x` | a két ablak tartalmat cserél, a kurzor a helyén marad (most a másik puffert mutatja) |
| `Ctrl-W r` | a két ablak helyet cserél, a kurzor megy az ablakával |
| `Ctrl-W H` / `Ctrl-W L` | egymás mellé, az aktív ablak a bal / a jobb oldalra |
| `Ctrl-W K` / `Ctrl-W J` | egymás alá, az aktív ablak felülre / alulra |
| `Ctrl-W ^` | osztás, a felső ablakban a másik (alternatív) puffer |
| `:close` / `Ctrl-W c` | az aktív ablak bezárása |
| `:only` / `Ctrl-W o` | csak az aktív ablak marad |
| `:q` `Ctrl-W q` `:hide` | két ablaknál az aktív ablak bezárása |

A `Ctrl-W` utáni betű `Ctrl`-lal is jó (`Ctrl-W Ctrl-X`, `Ctrl-W Ctrl-T`
stb.). Az irány szerinti lépések, a `t` `b` `x` `r` `H` `J` `K` `L` `^`, a
`:vertical`, a `:sb`, a `:sbn`, a `:sbp`, a `:bfirst`, a `:blast` és a `:hide` 256 KB-tól
működnek; 128 KB-on a `Ctrl-W j` és `k` a régi módon vált. Legfeljebb két
ablak lehet: a harmadik osztásra `E36: Not enough room` a válasz.

![Két ablak](kepek/split.png)

![Két ablak egymás mellett](kepek/vsplit.png)

### Fájlfa panel

256 KB-tól, lemezen (EXDOS). Az nvim-tree mintájára a `:tree` a képernyőt
függőlegesen kettéosztja: a bal oldalon egy keskeny, 23 oszlopos ablakban
egy `[tree]` nevű puffer mutatja a könyvtár tartalmát, a jobb oldali, 56
oszlopos ablakban marad az eddigi fájl. A gyökér az
aktuális fájl könyvtára (`:tree a:\prj` egy megadott könyvtár). Elöl a
könyvtárak vannak, utánuk a fájlok, mindkettő név szerint rendezve.

```
a:\prj\
- INC\
    DEFS.INC
  ERRORS.ERR
  MAIN.ASM
+ TOOLS\
```

A `+` egy becsukott, a `-` egy kibontott könyvtár; a kibontott könyvtár
tartalma két szóközzel beljebb kezdődik.

| Billentyű / parancs | Hatás |
|---|---|
| `:tree` / `:tree könyvtár` | a panel megnyitása (bal oldalon). Ha már nyitva van, bezárja |
| `Ctrl-W Ctrl-W` (vagy `Ctrl-W w`, `Ctrl-W h`, `Ctrl-W l`) | átlépés a panelre és vissza |
| ENTER egy könyvtáron | kibontja; ha már ki van bontva, becsukja |
| ENTER egy fájlon | megnyitja a jobb ablakban (a kurzor oda kerül) |
| ENTER a legfelső soron | egy könyvtárral feljebb (a gyökér a szülőkönyvtár lesz) |
| `j` `k` `/név` `gg` `G` | mozgás a panelen, mint bármelyik pufferben |
| `:q` / `:close` a panelen | a panel bezárása |

![Fájlfa panel: kibontott könyvtár, a jobb ablakban a megnyitott fájl](kepek/tree.png)

* A panel nem fájl: a `:w` (és a `:wq`) ezt írja rá: `E: The tree is not a
  file`, a kilépésnél nem kérdez rá. Ha a jobb ablakban mentetlen fájl volt,
  az ENTER után is megmarad pufferként (mint a `:e`-nél: `:ls`, `:b#`).
* Ha egyedül maradt (például a jobb ablakot bezártad), egy fájlon az ENTER
  újra kettéosztja a képernyőt.
* Ha már két ablak van, és egyik sem a panel, a `:tree` ezt írja: `E: Close
  a window first (:only)`.
* Egy könyvtár kibontásakor az EXDOS `DIR` parancsa fut (mint a `:e` fájl
  kiegészítésénél), ez floppyn egy-két másodperc. Egy könyvtárból legfeljebb
  200 név, a fában összesen legfeljebb 250 sor látszik (`E: The tree is
  full`). A panel egy saját 16 KB-os szegmenst kap.
* Az emulátor `FILE:` eszközén nincs könyvtárlista: `E: No files (the tree
  needs a disk)`.

### Két fájl összevetése (diff)

A vimdiff mintájára két fájl különbségei egymás alatt vagy egymás mellett
látszanak, színezve. Indítás: nyisd meg az egyik fájlt, aztán
`:diffsplit másik`: a másik fájl a felső ablakba kerül, mint a vimben.
Egymás mellé: `:vert diffsplit másik` (a másik fájl a bal ablakba kerül).
Ha már két ablak van nyitva két különböző fájllal, a `:diffthis` kapcsolja
be, és az ablakok maradnak, ahogy voltak. Utólag a `Ctrl-W H` egymás mellé,
a `Ctrl-W K` egymás alá teszi őket.

![Diff egymás mellett: :vert diffsplit](kepek/diff.png)

![Diff egymás alatt: :diffsplit, a két ablak együtt görög](kepek/diffh.png)

Jelölések:

* **Sötétkék szöveg (a „~” színe):** ez a sor csak ebben a fájlban van meg.
* **`-----` sor:** kitöltő sor. A másik fájlban ott sorok vannak, amelyek
  ebből hiányoznak; a kitöltés miatt a két oldal egymással szemben marad.
* **Kék háttér a soron belül:** módosított sor. Csak az eltérő rész kék (a
  sor közös eleje és vége nem). Ha egy oldalon semmi sem tér el (a másikba
  csak beszúrtak), ott egyetlen kék karakter mutatja a helyet.
* A többi sor mindkét fájlban egyforma.

A két ablak együtt görög (függőlegesen és vízszintesen is), a kurzor sorához
a másik ablak a megfelelő sort mutatja. Szerkesztés után a program magától
újra összeveti a fájlokat, amikor normál módba lépsz (beszúrás közben nem).

| Parancs | Hatás |
|---|---|
| `:diffsplit név` (`:diffs`) | a fájl megnyitása a felső ablakban és összevetése az alsóval |
| `:vert diffsplit név` | ugyanez egymás mellett: a fájl a bal ablakban |
| `:diffthis` (`:difft`) | a két nyitott ablak összevetése |
| `:diffoff` (`:diffo`) | a jelölés kikapcsolása (a két ablak marad) |
| `:diffupdate` (`:diffu`) | újra összevetés most |
| `]c` / `[c` | a következő / az előző eltérés elejére |
| `do` | az eltérő rész (amelyben a kurzor áll) átvétele a másik ablakból |
| `dp` | az eltérő rész átadása a másik ablakba |

A `do` és a `dp` egy lépésként visszavonható abban a pufferben, amelyik
változott. Ha egy blokk egyik oldalon üres (kitöltő sorok), a kurzor a
kitöltés alatti soron álljon. Ha egy ablak bezárul (`:q`, `:only`) vagy másik
puffert mutat, a diff kikapcsol.

Sebesség: kis fájloknál azonnali, két 60 KB-os fájlnál kb. 2 másodperc (ez
minden változtatás után újra lefut). A diff 256 KB memóriától működik (128
KB-on üzenetet kapsz).

### Behajtás (folding)

256 KB memóriától. Kézi behajtás, mint a vimben a `foldmethod=manual`:

| Billentyű | Hatás |
|---|---|
| `zf` + mozgás | a sorok behajtása, mint egy operátor: `zfj`, `zf2j`, `zfG`, `zfgg` |
| `zf` vizuális módban | a kijelölt sorok behajtása (`Vjjzf`) |
| `zo` / `zc` / `za` | a kurzornál álló behajtás kinyitása / becsukása / átváltása |
| `zR` / `zM` | az összes kinyitása / becsukása (az aktuális pufferben) |
| `zd` / `zE` | a kurzornál álló / az összes behajtás törlése (a szöveg megmarad) |

A becsukott rész egyetlen sorként látszik: `+--  12 lines: első sor---`.
Ahogy a vimben:

* `j` / `k` (és a nyilak) egy lépésben átlépik, a kurzor a behajtás első
  sorára áll.
* Az operátorok az egész behajtott részt veszik: `dd` vagy `yy` rajta az
  összes sort törli / másolja, `3dd` a behajtást egy sornak számolja.
* A becsukott részt kinyitja minden olyan parancs, amely bele lép: `h l 0 ^
  $ w b e W B E | f F t T ; ,`, keresés (`/ ? n N * #`), `%`, jelek, `{ }
  ( )`, `u`, `Ctrl-R`, és a beszúrás (`i a I A s S R C`). Az `o` alá, az
  `O` fölé nyit új sort, a `J` kinyitja.
* A `:` parancsok tartomány nélkül az egész behajtott részen futnak (`:s`,
  `:d`, `:normal`).
* A behajtás a szerkesztéssel együtt mozog. Egy új `zf` a vele átfedő régi behajtásokat törli (egymásba
  ágyazás nincs).

Legfeljebb 40 behajtás lehet (az összes pufferben együtt). Osztott
képernyőn mindkét ablak ugyanazt mutatja, ha ugyanaz a puffer.

### Szintaxiskiemelés

256 KB-tól az EPVI kiemeli a BASIC-, az assembly-, a C-forrásokat és a shell
szkripteket. A nyelvet a fájl kiterjesztéséből ismeri fel, bekapcsolni nem
kell; `:syntax off` (`:sy off`) kikapcsolja, `:sy on` vissza:

| Kiterjesztés | Nyelv | Kulcsszavak (vastag betű) | Megjegyzés (színes) |
|---|---|---|---|
| `.bas` | IS-BASIC | az IS-BASIC utasításai és függvényei (`PRINT`, `FOR`, `GOTO`, `CHR$`, `LOG10`, …) | `REM` után és `!` után a sor vége |
| `.asm` `.z80` `.s` `.inc` | Z80 assembly | a Z80 utasításai (`LD`, `DJNZ`, `LDIR`, …) és az assembler szavai (`ORG`, `EQU`, `DB`, `DW`, `DS`, `EXOS`, `INCLUDE`, `IF`, …) | `;` után a sor vége |
| `.c` `.h` | C | a C kulcsszavai (`int`, `for`, `while`, `return`, `struct`, …), az előfeldolgozó szavai (`include`, `define`, …) és néhány típus (`uint8_t`, `size_t`, …) | `//` után a sor vége, `/* … */` |
| `.sh` | EPBASH (bash) szkript | `if then else fi for while do done case esac function echo cd export …` | `#` után a sor vége (szó elején) |

* A kulcsszavak **vastag** betűvel látszanak, kis- és nagybetűvel írva is
  (`ld` és `LD`). A megjegyzések a `~` sorok **színével** (világoskék).
* Idézőjelek közötti szövegben nincs kiemelés: a `PRINT "FOR"` szövegében
  a `FOR`, a `DB "a;b"`-ben a `;` nem számít. Assemblyben az `'` is
  szöveget kezd (`CP ';'`), kivéve egy szó után (`EX AF,AF'`).
* C-ben a `/* … */` megjegyzés soronként látszik: a következő sorra átnyúló
  megjegyzés folytatását az EPVI akkor ismeri fel, ha a sor egy magában
  álló `*`-gal kezdődik (` * szöveg`, ` */`). C-ben és szkriptben a `\"` nem
  zárja le a szöveget.
* **Zárójelpár:** ha a kurzor egy `( ) [ ] { }` zárójelen áll, a párja
  kiemelve (kék alapon) látszik, minden fájlban (legfeljebb 3000 karakter
  távolságig, tördelt sor folytatásában nem).
* A keresési találat és a kijelölés a megjegyzésben zöld alapon látszik
  (máshol fehéren kéken).
* Nem jár kiemelés: egy tördelt sor folytatásának (`:set wrap`), oldalra
  görgetett képnek (ha a kurzor a 80. oszlopon túl van), a diff
  nézetnek és más kiterjesztésű fájloknak. 128 KB-on nincs kiemelés.

![Szintaxiskiemelés](kepek/syntax.png)

![C forrás, a zárójelpár kiemelve](kepek/syntax_c.png)

### Programozás: definíció, hibalista, BASIC sorszámok

256 KB-tól.

**Ugrás a definícióra (`gd`, `gD`).** Assemblyben a kurzor alatti címke
definíciójára ugrik: arra a sorra, amely ezzel a címkével kezdődik (`kiir:`
vagy `kiir equ 5`). BASIC-ben egy szám (például a `GOSUB 100` vagy `GOTO 10`
száma) a sorszámú sorra visz. Más szónál, vagy ha nincs ilyen definíció, a
szó első egész szavas előfordulására ugrik a fájl elejétől. A `''` visszavisz.

**Címkelista (`gO`).** A live grep nyílik meg a `^\<` (assembly és más
fájlok: a sor elején álló szavak) vagy a `DEF \<` (BASIC) mintával, és
mint a live grep, minden nyitott pufferben keres. Gépelve szűr (`gO` `cs` → a `cs`-sel kezdődő címkék), ENTER a kiválasztott sorra
ugrik, ESC vissza.

![Címkelista: gO](kepek/golabels.png)

**Hibalista (`:cn` `:cp` `:cc` `:cl`).** Az EPBASH (1.13-tól) `asm`
fordítója az EPVI `:run` parancsa után a forrás mellé az `ERRORS.ERR`
fájlba írja a hibákat (soronként `fájl:sor: üzenet`, legfeljebb 10), sikeres
fordításnál törli (az EPBASH 1.19-től a shellben kiadott `asm` is). Az EPVI az aktuális fájl könyvtárából olvassa, és ha ott
nincs, az egy szinttel feljebb lévőből (többfájlos projekt: a hibafájl a
`PROJECT.PRJ` mellett van, a hibás fájl útvonala benne teljes):

| Parancs | Hatás |
|---|---|
| `:cn` `:cnext` | a következő hiba: a fájlt megnyitja (ha más fájlban van, például egy `INCLUDE` fájlban), a sorra áll, az üzenet a státuszsorban: `(2 of 3) unknown instruction` |
| `:cp` `:cprevious` | az előző hiba |
| `:cc` / `:cc 3` | a mostani / a 3. hiba újra |
| `:cfir` `:cr` / `:cla` | az első / az utolsó hiba |
| `:cl` `:clist` | az összes hiba listája (bármely billentyű: vissza) |

A `:run` utáni visszatéréskor a kurzor már az első hibán áll, ezért az első
`:cn` a második hibára visz (mint a vimben a `:make` után). Ha az
`ERRORS.ERR` megváltozott, az EPVI újra beolvassa. Üzenetek: `E553: No more
items`, `E42: No Errors`, `E40: Can't open errorfile ERRORS.ERR`.

![Hibalista: :cl](kepek/clist.png)

**Fájl megnyitása a kurzor alól (`gf`).** Ha a sorban idézőjel van
(`INCLUDE "inc/rajz.inc"`, `INCBIN 'kep.bin'`), az idézőjelek közötti
nevet, különben a kurzor alatti fájlnevet (például egy `PROJECT.PRJ` sorát)
nyitja meg saját pufferben, mint a `:e`. A név az aktuális fájl könyvtárához
képest értendő (ha nincs benne meghajtó vagy `\` az elején), a `/` helyett
`\` kerül. A `Ctrl-^` (`:b#`) visszavisz. Üzenetek: `E446: No file name
under cursor`, `E447: Can't find file "..."`.

![gf egy INCLUDE soron](kepek/gf.png)

**Súgó a kurzor alatt (`K`).** A `K` a kurzor alatti szóhoz ad rövid
leírást (angolul, mint az EPVI többi szövege), a képernyő alján, kék
sávban. Egy billentyű eltünteti (ez a billentyű nem fut le parancsként).

| A kurzor alatt | Amit mutat |
|---|---|
| Z80 utasítás (`ld`, `ldir`, `djnz`, `bit`, `sbc`...; mind a 68, az `sll` is) | az alakjai, a hatása, a flagek, néhol az ütemszám |
| `EXOS` | az EXOS hívás módja (`RST 30h` + a szám, regiszterek) |
| egy szám egy `EXOS` szót tartalmazó sorban (`EXOS 6`) | az EXOS hívás (0-11, 16-34): bemenő és visszaadott regiszterek |
| bármely más szám (`out (0B4h),a`, `in a,(#B5)`, `PORTB5 equ 0xB5`) | a port (80h-83h Nick, A0h-AFh hang, B0h-B7h, BFh): a bitjei |

A számok lehetnek tízesek (`180`), `0B4h`, `0xB4`, `#B4` vagy `$B4`
alakúak. Ha nincs leírás: `E149: Sorry, no help for ...`, ha a kurzor nem
szón áll: `E348: No string under cursor`. A leírások forrása az EXOS 2.1
Műszaki Leírás és a Z80 utasításkészlet; a szövegük a forrásban a
`tools/khelp.txt` fájlban van (a fordítás tömörítve teszi be).

![K egy LDIR utasításon](kepek/khelp.png)

**Többfájlos projekt.** Az EPBASH 1.15-től egy könyvtárban lévő
`PROJECT.PRJ` sorolja fel a forrásfájlokat; a `:run` / `:debug` bármelyik
fájlból (`.inc`-ből is) az egész projektet fordítja. Az EPVI ehhez a
megnyitott fájl útvonalát küldi, mint eddig; a hibák után a `:cn` / `:cp`
átlép abba a fájlba, amelyikben a hiba van (ha az aktuális puffer
módosult, az a háttérben megmarad, mint a `:e`-nél egy másik pufferben).
A projekt létrehozását és használatát az 5. fejezet mutatja be
lépésenként, képekkel.

**BASIC sorszámok.** `.bas` fájlban:

* Új sornál (ENTER beszúrás közben, `o`, `O`) az EPVI a sor elejére írja a
  következő sorszámot és egy szóközt: az előző sor száma + 10, vagy ha a
  következő sor száma ennél kisebb, a kettő közepe (`10` és `20` között
  `15`). Ha nincs hely (`10` és `11` között), vagy az előző sornak nincs
  száma, nem ír semmit. `:autonumber off` (`:auto off`) kikapcsolja.
* `:renum` (`:ren`) újraszámozza a sorokat 100-tól 10-esével; `:renum 1000`
  1000-től, `:renum 10 5` 10-től 5-ösével. A sorokra mutató számokat is
  átírja: `GOTO`, `GOSUB` (az `ON … GOTO 10, 20, 30` listákat is), `THEN`,
  `ELSE`, `RESTORE`, `RUN` után. Idézőjelek közötti szövegben, `REM` és `!`
  után nem nyúl semmihez. Egy `u` visszavonja az egészet. Legfeljebb 1200
  számozott sor, a legnagyobb szám 9999 (`E: the numbers would go above
  9999`). Nem létező sorra mutató szám marad, ahogy volt.

![:renum után](kepek/renum.png)

### Nagy fájlok részekben

256 KB-tól. Ha egy fájl nem fér el egy pufferben (63 KB fölött), a betöltés
után az EPVI újra beolvassa, és kb. 24 KB-os részekre bontja (mindig egy
sor végén; egy 32 KB-nál hosszabb sor a rész határán kettéválik, de
mentéskor újra egy sor lesz). A részek a memóriában vannak (a szabad
szegmensekben), a pufferben egyszerre egy látszik és szerkeszthető.

| Parancs | Hatás |
|---|---|
| `:part` | hol tartunk: `"NAGY.TXT" part 2/5, lines 632-1262 of 2600` |
| `:part 3` | a 3. részre vált |
| `:part +` / `:part -` | a következő / az előző részre |
| `:w` `:wq` `:x` `ZZ` | az egész fájlt menti, minden részével |
| `:w más.txt` / `:sav más.txt` | az egészet egy másik fájlba (a `:sav` után ezzel a névvel folytatódik) |

![Egy 100 KB-os fájl 3. része](kepek/parts.png)

* Váltáskor a módosított rész visszakerül a többi közé, a puffer a másikat
  kapja (egy 24 KB-os rész kb. 4 másodperc). A visszavonás a váltásnál
  újraindul. Ha valamelyik rész módosult, a puffer módosítottnak számít,
  amíg nem mented (`:q` → `E37`).
* A sorszámok a részen belüliek (`G` a rész végére, `gg` az elejére visz),
  a `:part` és a betöltés üzenete mutatja a rész helyét az egész fájlban.
* A keresés, a `:s`, a `:g` és a többi parancs csak az aktuális részben
  dolgozik.
* Betöltés: egy 585 KB-os fájl kb. 2 perc (az első 63 KB betöltése után a
  részekre bontás). Swap fájl nem készül hozzá.
* Ha nincs elég memória a részekhez: `E: Not enough memory: the
  buffer has no name now`. Ilyenkor a pufferben csak a fájl eleje van,
  és név nélkül marad, hogy egy `:w` ne írja felül vele a fájlt. 128 KB-on
  részek nincsenek: a betöltés a 25 KB-nál megáll (`E: Text buffer full`).
* Egyszerre egy fájl lehet részekben. Ha a pufferébe más fájl kerül
  (`:e`), a részek eltűnnek (a mentetlen változásokkal együtt, ezért a
  `:e` előbb `E37`-tel szól). A `:file új` átnevezés is véget vet neki.

### Swap fájl (helyreállítás)

256 KB-tól. Ha egy névvel rendelkező puffer módosult, és kb. 4 másodpercig
nem nyomsz billentyűt, az EPVI a szövegét egy swap fájlba menti a fájl
mellé. A neve: a kiterjesztés helyén `_` és az eredeti kiterjesztés első
két betűje (`PROBA.ASM` → `PROBA._AS`, `LEVEL.TXT` → `LEVEL._TX`,
kiterjesztés nélkül `NEV._`). Újra csak akkor írja, ha a szöveg azóta
változott. A parancssor használata közben nem ír.

* Mentéskor (`:w`) a swap fájl a következő tétlen pillanatban törlődik,
  kilépéskor (`:q`, `:q!`, `:wq`, `:run` ...) azonnal.
* Ha egy fájl megnyitásakor már ott van a swap fájlja (az EPVI lefagyott
  vagy kikapcsolták a gépet), a státuszsor szól: `W: PROBA._AS found:
  :recover`. A **`:recover`** (`:rec`) a puffer szövegét a swap fájl
  tartalmára cseréli (a puffer módosított lesz, `:w` menti); ez nem
  vonható vissza. Ha nem kell, egyszerűen dolgozz tovább: az első tétlen
  pillanatban az EPVI felülírja, mentéskor törli.
* `:swapfile off` (`:sw off`) kikapcsolja (például írásvédett lemeznél),
  `:sw on` vissza.
* A törléshez az EXDOS `ERASE` parancsát használja. Az emulátor `FILE:`
  eszközén a swap fájl megmarad.

![Swap fájl a megnyitáskor](kepek/swap.png)

### Ékezetes betűk

256 KB-tól az EPVI ismeri a magyar ékezetes betűket. A fájlban UTF-8
kódolással vannak, ahogy a Linux, a Windows és az EPINFO exportja is írja
őket, a képernyőn pedig egy-egy betűként látszanak:

![Ékezetes levél az EPVI-ben](kepek/ekezet.png)

**Gépelés** beszúró módban (`i`, `a`, `o` után): ALT + a magánhangzó.
Ugyanazt a billentyűt újra lenyomva a kurzor előtti betű a következő
változatra cserélődik, a sor után a nagybetűk jönnek, aztán elölről:

| Billentyű | Egyszer | Újra | Újra | Újra | Újra | Újra |
|---|---|---|---|---|---|---|
| ALT+a | á | Á | á | | | |
| ALT+e | é | É | é | | | |
| ALT+i | í | Í | í | | | |
| ALT+o | ó | ö | ő | Ó | Ö | Ő |
| ALT+u | ú | ü | ű | Ú | Ü | Ű |

Ez ugyanaz a kiosztás, mint az EPBASH parancssorában és szerkesztőiben. A
gép ALT billentyűje az emulátorban a jobb oldali Alt (AltGr).

Tudnivalók:

* Mentéskor az ékezetes betű két bájtként (UTF-8) kerül a fájlba, például
  az á `C3 A1`. Ugyanazt kapod vissza, amit beolvastál.
* Ha egy fájlban más, nem ASCII bájt is van (például más nyelv betűi vagy
  egy bináris fájl), és ez az első ékezetes betű előtt jön, az EPVI a
  teljes fájlt változtatás nélkül, bájtonként tölti be és menti vissza,
  ékezetek nélkül. Ha csak az ékezetes betűk után jön, az ékezetes betűk
  UTF-8 kódolással maradnak, a szokatlan bájtok pedig egyenként
  változatlanul kerülnek vissza.
* Az ékezetes betű a szövegben egy karakter: az `x` egyben törli, a `l`
  egyben lép át rajta, a sor hossza és az oszlop szerint számol.
* Az 1.21.2-től a parancssorban (`:`, `/`, `?`) is lehet ékezetes betűt
  gépelni, ugyanígy. Az 1.24.1-től a felülíró módban (`R`) is: az új betű
  a kurzor alattit írja felül, a BACKSPACE visszaadja.
* Az `f` `t` `F` `T` után (1.24.1-től) az ALT + magánhangzó a magánhangzó
  bármelyik ékezetes alakját megtalálja, kicsit és nagyot is: az
  `f` ALT+o a következő ó, ö, ő, Ó, Ö vagy Ő betűre ugrik, a `;` és a `,`
  ugyanígy ismétli. Az `r` után az ALT nem ad ékezetes betűt (a billentyű
  ott nem csinál semmit, mint az ESC); ékezetes betűre cseréléshez:
  `s`, majd ALT + a magánhangzó, végül ESC.
* A `~`, `g~`, `gU`, `gu` és a vizuális `U` `u` `~` az ékezetes betűket
  is váltja. A `[[:upper:]]` és a `[[:lower:]]` csak az angol betűket
  ismeri. A `:sort` az ékezetes betűket az angol betűk után rendezi, mint
  a vim, de egymás közti sorrendjük eltérhet a vimétől.
* A 63 KB-nál nagyobb fájl részei (`:part`) is ékezetesek (1.21.2-től).
* 128 KB-on a fájl bájtonként töltődik be: az ékezetes betű két jelként
  látszik, de mentéskor így is változatlanul kerül vissza.
* A 9 pontsoros betűkben a jel közvetlenül a betű fölött van, az ü és az
  ű, az ö és az ő a vonások irányáról ismerhető fel (két pont, illetve két
  ferde vonás).

### Külső joystick

256 KB-tól a gép hátulján lévő két joystick-csatlakozóra dugott joystick
billentyűként működik, ugyanúgy, mint az EPBASH 1.24.1-ben:

| Joystick | Hatás |
|---|---|
| fel, le, balra, jobbra | a nyilak (lenyomva tartva ismétel) |
| a gomb (elengedéskor) | ENTER |
| gomb + fel / gomb + le | lapozás felfelé / lefelé (SHIFT + nyíl, mint `Ctrl-B` / `Ctrl-F`) |
| gomb + balra | ESC |
| gomb + jobbra | TAB |
| második / harmadik gomb | ESC / TAB |

A két joystick egyformán működik. Ha egyszerre két ellentétes irány
látszik (ilyet csak egér ad), az EPVI nem vesz róla tudomást. A gép
billentyűzetén lévő botkormány eddig is a nyilakkal volt azonos, ezt az
EXOS intézi. Emulátorban (ep128emu) a joystick a beállított
billentyűkkel vagy egy valódi játékvezérlővel próbálható ki.

### Beállítások

| Parancs | Hatás |
|---|---|
| `:set nu` / `:set nonu` | sorszámok be / ki (`number`) |
| `:set ic` / `:set noic` | a kis- és nagybetű nem számít a keresésben (`ignorecase`) |
| `:set scs` / `:set noscs` | okos kis- és nagybetű: nagybetűs mintánál mégis számít (`smartcase`) |
| `:set ai` / `:set noai` | automatikus behúzás új sornál (`autoindent`) |
| `:set hls` / `:set nohls` | a keresési találatok kiemelése be / ki (`hlsearch`, alapból be) |
| `:set wrap` / `:set nowrap` | sortördelés be / ki (alapból ki) |
| `:set ts=4` | tabulátorszélesség (`tabstop`): 1, 2, 4, 8 vagy 16 (alapból 8) |
| `:set sw=4` | a `>>` `<<` `>` `<` és a beszúrásbeli `Ctrl-T` behúzása (`shiftwidth`), 1–16 (alapból 8) |
| `:set et` / `:set noet` | beszúráskor a TAB szóközöket ír a következő tabulátorig; a behúzás is szóközökből áll (`expandtab`, alapból ki) |

Egyszerre több is megadható: `:set nu ic scs`. Az állandó beállítások az
`EPVI.RC` indítófájlba írhatók (lásd 1. Indítás).

A behúzás (`>>`) `noet` mellett akkor ír TAB-ot, ha `sw` = `ts`; különben
`sw` darab szóközt (a vim ilyenkor TAB-okat és szóközöket kever). A `<<` egy
TAB-ot vagy legfeljebb `sw` szóközt vesz el.

![Súgó 1. oldal](kepek/help1.png)

## 5. Többfájlos projektek

Egy nagyobb programot érdemes több fájlba szétszedni: egy fájlba a
főprogram, egy másikba a kiíró rutinok, egy harmadikba a közös állandók.
Így minden fájl rövid és áttekinthető marad, és egy jól sikerült rutint
másik programban is fel lehet használni. Ehhez az EPVI mellett az EPBASH
shell kell (1.15 vagy újabb), mert ő fordít; a fejezet képei az EPBASH
1.18-cal készültek, 1 MB memóriával.

A projekt lényege egyetlen szöveges fájl, a `PROJECT.PRJ`. Ez sorolja fel,
mely fájlokból áll a program. Ha egy könyvtárban van ilyen fájl, akkor
az ottani bármelyik assembly fájlban kiadott `:run` vagy `:debug` az egész
projektet fordítja, nem csak az éppen nyitott fájlt.

### Mire jó, mi történik nélküle?

A példa egy csillagrajzoló program három fájlban, a `CSILLAG` könyvtárban:

| Fájl | Mi van benne |
|---|---|
| `main.asm` | a főprogram: sorról sorra egyre több csillagot rajzol |
| `kiir.asm` | két rutin: `kiir` egy karaktert ír ki, `ujsor` sort emel |
| `defs.inc` | közös állandók: hány sor legyen, és mi a csillag kódja |

A `main.asm` meghívja a `kiir` rutint, de az a `kiir.asm`-ben van. Ha még
nincs `PROJECT.PRJ`, a `:run` csak a `main.asm`-et fordítja le, és a
fordító nem találja a `kiir` címkét:

![Projekt nélkül a :run csak egy fájlt fordít: undefined label](kepek/pj0.png)

A státuszsorban ez áll: `7: undefined label`, a kurzor a 7. soron, a
`CALL kiir`-en van. A program nem hibás, csak a fordító nem tudja, hogy a
`kiir.asm` is hozzá tartozik. Ezt mondja meg neki a `PROJECT.PRJ`.

### 1. lépés: a fájlok egy könyvtárban

A shellben lépj be a könyvtárba, és nézd meg, mi van benne:

```
cd csillag
ls -l
```

![A projekt könyvtára, még PROJECT.PRJ nélkül](kepek/pj1.png)

A fájlokat bármelyik szerkesztővel megírhatod; az EPVI-ben `epvi main.asm`,
mentés `:w`. A kis- és nagybetű a fájlnevekben mindegy.

### 2. lépés: a PROJECT.PRJ megírása

Nyisd meg az EPVI-ben a még nem létező fájlt:

```
epvi project.prj
```

Az `i` gombbal kezdj írni, és írd be soronként a forrásfájlokat abban a
sorrendben, ahogy a fordítónak fel kell dolgoznia őket. Az első a
főprogram legyen, mert annak az elején van az `ORG`:

```
; csillagok: harom forrasfajl egy programban
out=csillag.com
main.asm
kiir.asm
```

![A PROJECT.PRJ beírása az EPVI-ben](kepek/pj2.png)

Végül ESC, és `:w` menti. A fájl szabályai:

* Soronként egy fájlnév, a `PROJECT.PRJ` könyvtárához képest. Alkönyvtár
  is lehet: `inc/defs.inc`; a `/` és a `\` egyformán jó.
* A `;` vagy `#` jellel kezdődő sor megjegyzés, az üres sor kimarad.
* `out=név`: a kész program neve. Ha nincs ilyen sor, az első fájl neve
  `.com` végződéssel (itt `main.com`).
* `list=név`: ha megadod, a fordító ide írja a fordítási listát (cím, kód
  és forrássor egymás mellett).
* Legfeljebb 40 fájl, egy sor legfeljebb 80 karakter.

Az `INCLUDE`-dal behúzott fájlokat (itt a `defs.inc`-t) nem kell
felsorolni: a fordító ott olvassa be őket, ahol az `INCLUDE` sor áll.

### 3. lépés: a fájlok közötti kapcsolat

A `main.asm` eleje az állandókat húzza be, a többi a főprogram:

![A főprogram: INCLUDE "defs.inc", CALL kiir](kepek/pj3.png)

A `CALL kiir` és a `CALL ujsor` egy másik fájl címkéjére mutat. A
projektben minden fájl címkéi közösek, ezért ezt semmivel nem kell
jelölni. A `SOROK` és a `CSILLAG` a `defs.inc`-ben van; ha a `SOROK EQU 5`
helyére `SOROK EQU 8`-at írsz, nyolc sor lesz.

Két kényelmes lépés a fájlok között:

* **`gf`** (go to file) egy `INCLUDE "defs.inc"` sorban megnyitja a
  `defs.inc`-et, egy `PROJECT.PRJ` sorban pedig a sorban álló fájlt. A
  `Ctrl-^` visszavisz az előző fájlba.

  ![gf az INCLUDE soron: megnyílt a defs.inc](kepek/pj8.png)

* **`:tree`** bal oldalt megmutatja a könyvtár fájljait. A `/` keres a
  listában, az ENTER megnyitja a fájlt jobb oldalt, a `Ctrl-w Ctrl-w`
  átvált a panel és a szöveg között (a 4. fejezet „Fájlfa panel” része írja
  le).

  ![A fájlfa panel: a kiir.asm megnyitva](kepek/pj4.png)

Minden megnyitott fájl külön pufferben marad; a `:ls` felsorolja őket, a
`:bn` / `:bp` vált közöttük, a `:vsplit` kettőt mutat egymás mellett.

### 4. lépés: fordítás és futtatás bármelyik fájlból

Most már bármelyik fájlban állsz (a fenti képen a `kiir.asm`-ben), a
`:run` az egész projektet fordítja. Az EPVI menti a fájlt, és szól a
shellnek; a shell megkeresi a `PROJECT.PRJ`-t, lefordítja a felsorolt
fájlokat, és elindítja a kész `csillag.com`-ot:

![A program fut: öt sor csillag](kepek/pj5.png)

Egy gombnyomásra visszakerülsz az EPVI-be, ugyanabba a fájlba és sorba.
A `csillag.com` a `PROJECT.PRJ` mellé kerül, a shellből is elindítható:

![A könyvtár a fordítás után: megjelent a csillag.com](kepek/pj12.png)

A `PROJECT.PRJ`-t először a nyitott fájl saját könyvtárában keresi a
shell, ha ott nincs, egy szinttel feljebb. Így egy `inc` alkönyvtárban
lévő fájlból is működik a `:run`, ha a `PROJECT.PRJ` a szülő
könyvtárban van. A projekt az `.asm`, `.z80`, `.s` és `.inc` fájlokra
vonatkozik; egy `.bas` vagy `.sh` fájl `:run`-ja nem nézi.

### 5. lépés: hiba egy másik fájlban

Tegyük fel, hogy a `kiir.asm` 3. sorában elírás van (`EXOZ 7` az `EXOS 7`
helyett), és te a `main.asm`-ben adod ki a `:run`-t. A fordító megáll, a
shell pedig azonnal a hibás fájlt nyitja meg, a hibás sorra állva; az
üzenet a státuszsorban van:

![Hiba a kiir.asm 3. sorában: az EPVI odaugrott](kepek/pj6.png)

A hibák egy `ERRORS.ERR` nevű fájlba kerülnek a `PROJECT.PRJ` mellé,
soronként `fájl:sor: üzenet` alakban, teljes útvonallal. Az EPVI ebből
dolgozik:

| Parancs | Mit csinál |
|---|---|
| `:cl` | felsorolja a hibákat |
| `:cn` / `:cp` | a következő / előző hiba; ha az másik fájlban van, azt nyitja meg |
| `:cc` | újra az aktuális hiba |
| `:cfirst` / `:clast` | az első / utolsó hiba |

![A :cl listája: egy hiba a kiir.asm 3. sorában](kepek/pj7.png)

Ha nincs több hiba, a `:cn` ezt írja: `E553: No more items`. A fordító
sokszor már az első hibánál megáll, ilyenkor egy sor van a listában:
javítsd ki (`:s/EXOZ/EXOS/`, `:w`), és add ki újra a `:run`-t. A hibátlan
`:run` törli az `ERRORS.ERR`-t, és elindul a program.

Ha egy fájl módosult, és a `:cn` egy másik fájlba visz, a módosított
puffer a háttérben megmarad, ahogy a `:e`-nél; a `:w` vagy a `:wa`
menti.

### 6. lépés: lépésenkénti hibakeresés

A `:debug` ugyanúgy az egész projektet fordítja, és az EPZ80 debuggert
indítja a kurzor során. Az EPZ80 maga is megkeresi a `PROJECT.PRJ`-t, így
lépés közben a forrás minden fájlját ismeri. Az **E** gomb visszavisz az EPVI-be, abba a fájlba és sorba,
ahol a program éppen áll. A teljes menetet, képekkel, a „Programírás:
EPVI, shell és EPZ80 együtt” fejezet írja le egy egyfájlos példán; a projekt ebben semmit nem változtat.

### A shellből

A shellben a projekt könyvtárában fájlnév nélkül is lehet fordítani:

| Parancs | Mit csinál |
|---|---|
| `asm` | lefordítja a projektet (a `PROJECT.PRJ` szerint) |
| `asm -r` | lefordítja és el is indítja |
| `epvi project.prj` | a projekt fájllistájának szerkesztése; egy sorban `gf` megnyitja a fájlt |

### Összefoglalás

1. Tedd a forrásfájlokat egy könyvtárba.
2. Írj melléjük egy `PROJECT.PRJ`-t: soronként egy forrásfájl, a
   főprogrammal kezdve, és ha kell, `out=` a program nevével.
3. Az `INCLUDE`-dal behúzott fájlokat ne sorold fel.
4. Bármelyik fájlban `:run` (fordít és futtat) vagy `:debug` (EPZ80).
5. Hiba esetén az EPVI a hibás fájlt nyitja meg; `:cl`, `:cn`, `:cp`.
6. Fájlok között: `gf`, `Ctrl-^`, `:tree`, `:ls`, `:bn`.

## 6. Hibakeresés: BASIC és gépi kód együtt

Sok Enterprise 128-as BASIC program tartalmaz egy kis gépi kódot is: a
`CODE` sorok a memóriába teszik, az `USR` hívja meg. Az ilyen program
hibáját eddig nehéz volt megtalálni, mert a BASIC részt és a gépi kódot
más-más eszköz mutatja. Az EPVI `:debug` parancsa most mindkettőt
kezeli: a BASIC sorokat az **EPBA** (IS-BASIC oktató és debugger) lépteti,
a gépi kódot az **EPZ80**, és a program állapota velük megy oda-vissza.
Ebből a fejezetből megtanulod, hogyan.

A fejezet képei emulátorban készültek, SD kártyáról, 640 KB memóriával.

### Mi kell hozzá?

* Az **EPBASH** 1.19 vagy újabb (ebben van az EPBA 1.0 is, az
  `epbash_1.19_sdkartya.zip` csomagban). A shellt kell elsőként
  elindítani, abból az EPVI-t. Az SD kártya `DEMO` könyvtárában egy
  rövidebb próba is van: a `KOD.BAS` 50. során a `:debug` az EPZ80-at
  nyitja meg.
* A `BIN` könyvtárban az `EPVI.COM`, az `EPBA.COM` és `EPBA.DAT`, valamint
  az `EPZ80.COM` és `EPZ80.DAT` (EPZ80 1.7.2 vagy újabb). Mind ugyanazon
  a lemezen vagy partíción legyen, mint a `BASH.COM`.
* A `.bas` fájl **szöveges** legyen, ahogy az EPVI-ben írod, vagy ahogy a
  BASIC `LIST "fájl"` parancsa kiírja. A tokenizált (`SAVE`-vel mentett)
  programot az EPVI nem tudja szövegként megnyitni.
* A lemezen kb. 35 KB szabad hely: a programok ennyi átmeneti fájlon
  (`EPBA.ASM`, `EPBA.CTX`, `EPBA.OUT`) adják át egymásnak az állapotot. Ezeket
  az EPBA a végén törli. Ha nincs elég hely, az EPBA kiírja, és magában
  folytatja.

Egy szabály mindent eldönt: **a `:debug` arra a sorra vonatkozik, amelyiken
a kurzor áll.** BASIC soron az EPBA indul, gépi kódos soron (egy `CODE`
sor, vagy egy sor `USR` hívással) az EPZ80. Ezt nem neked kell
megmondani, az EPBA ismeri fel.

### A példaprogram

```
10 PROGRAM "KOD.BAS"
20 ALLOCATE 100
30 CODE KETSZER=HEX$("29,22,40,13,C9")
40 CODE M=HEX$("3E,07,85,6F,C9")
50 LET S=0
60 FOR I=1 TO 3
70 LET S=S+USR(KETSZER,I)
80 NEXT I
90 PRINT S;USR(M,1)
100 LET V=PEEK(4928)
110 PRINT V
```

Két kis gépi kódos rutin van benne. A `KETSZER` megduplázza a kapott
számot (`ADD HL,HL`), és az eredményt a 4928-as (1340h) címre is
beírja; az `M` 7-et ad hozzá. A ciklus háromszor hívja a `KETSZER`-t, a
végén `S` = 2 + 4 + 6 = 12. A 100. sor kiolvassa, mit írt a gépi kód a
memóriába.

### 1. BASIC sor léptetése: EPBA

Nyisd meg a programot (`epvi kod.bas`), állj egy BASIC sorra, például az 5.
sorra (`5G`, ez a `LET S=0`), és add ki a `:debug`-ot:

![A kurzor az 5. soron, egy BASIC soron](kepek/kb1.png)

Az EPVI elmenti a fájlt, és átadja az EPBA-nak. Az EPBA a program első
során áll, és kijelöli azt a sort, ahonnan a `:debug`-ot kérted. A **G**
odáig futtatja a programot, az **F5** soronként lép, az **F6** átlép, az
**F7** futtat:

![Az EPBA a program elején, a kijelölt sor az 50-es](kepek/kb2.png)

Minden lépésnél az EPBA el is magyarázza, mit csinál a sor. Két **F5**
után a `CODE` sornál tart: ez teszi a memóriába a gépi kódot.

![Az EPBA a CODE soron, magyarázattal](kepek/kb3.png)

Az **E** gomb visszavisz az EPVI-be, arra a sorra, ahol az EPBA állt.

### 2. Gépi kódos sor: EPZ80

Most állj a 7. sorra, a `LET S=S+USR(KETSZER,I)`-re, és add ki itt a
`:debug`-ot:

![A kurzor az USR hívás során](kepek/kb4.png)

Az EPBA a háttérben, a képernyőn semmit nem mutatva lefuttatja a
programot az első `USR` hívásig. Ott megáll, és a gépi kódot
átadja az EPZ80-nak, a valódi állapotban: a `CODE` sorok már a memóriában
vannak, a HL-ben a BASIC által átadott szám (az `I` = 1), a memória az,
amit a program addig csinált:

![Az EPZ80 a KETSZER rutin elején: HL = 1](kepek/kb5.png)

Az EPZ80-ban a forrás egy rendes assembly program (`EPBA.ASM`), amelyet
az EPBA fejtett vissza a memóriából, címkékkel, megjegyzésben a BASIC
sorszámokkal. Az **F5** utasításonként lép, közben látszanak a
regiszterek, a jelzőbitek és a memória. Két lépés után a HL már 2, és az
`LD (1340h),HL` a memóriába is beírta:

![Két lépés után: HL = 2, a memóriában is](kepek/kb6.png)

A `RET` után a kód véget ért, a PC 0000h lesz (a verem tetejére az EPBA
ezt a visszatérési címet tette):

![A RET után: a kód lefutott](kepek/kb7.png)

### 3. Vissza az EPVI-be, és tovább az EPBA-val

Az EPZ80-ban az **E** az EPVI-be visz, a hívás **utáni** sorra (itt a 8.
sorra, a `NEXT I`-re):

![Vissza az EPVI-ben, a 8. soron](kepek/kb8.png)

Itt add ki újra a `:debug`-ot. Az EPBA onnan folytatja, ahol a gépi kód
véget ért: a változók megvannak (`I` = 1), az `USR` értéke az, amit az
EPZ80-ban léptetett kód adott (`S` = 2), és a memóriában is ott van, amit
a kód írt:

![Az EPBA ott folytatja: S = 2, I = 1](kepek/kb9.png)

Ez úgy működik, hogy az EPBA gyorsan újra lefuttatja a programot a
hívásig, és ott a gépi kód helyett az EPZ80 eredményét teszi be (a HL-t
és a megváltozott memóriát). A program szövege közben nem változhat; ha
mégis megváltozott, lásd alább.

### 4. Az EPBA-ból közvetlenül a gépi kódba

Ha az EPBA egy `USR` hívást tartalmazó sorhoz ér, az alsó sorban ez áll:
**A a gépi kódba**:

![Az EPBA az USR soron: A a gépi kódba](kepek/kb10.png)

Az **A** megnyitja a hívást az EPZ80-ban, ugyanúgy, mint az EPVI-ből, csak
most `I` = 2, ezért a HL is 2:

![Az EPZ80 az EPBA-ból: HL = 2](kepek/kb11.png)

Ilyenkor az EPZ80 **E** gombja az EPBA-ba tér vissza (nem az EPVI-be), a
hívás utáni sorra, a kód eredményével (`S` = 6):

![Vissza az EPBA-ban: S = 6, I = 2](kepek/kb12.png)

A második rutin, az `M` ugyanígy léptethető: az EPVI-ben a 9. soron
`:debug`, az EPZ80-ban **F5**-tel végig, **E**, majd a 10. soron
`:debug`. A program saját képernyője is megmarad (a `12  8` a 90.
sor kiírása):

![A második rutin után: a program kiírása is látszik](kepek/kb14.png)

A program végén a 100. sor kiolvassa a memóriát. A `V` = 6: ezt a
`KETSZER` írta oda a harmadik hívásban.

![A program vége: V = 6, amit a gépi kód írt](kepek/kb15.png)

### Ha közben átírod a programot

Ha az EPVI-ben megváltoztatod a `.bas` fájlt, a régi állapot már nem
érvényes, hiszen más program fut. Ilyenkor a következő `:debug`-nál az
EPBA elölről kezdi a programot, az első soron áll, és kijelöli a kért
sort; a régi átmeneti fájlokat törli:

![Átírt program után: az EPBA elölről kezdi](kepek/kb16.png)

Az `EPBA.ASM` csak egy átmeneti másolat. Amit az EPZ80-ban ebben a
forrásban átírsz, az nem kerül vissza a `.bas` fájlba (a fájl eleje ezt
ki is írja). A gépi kódot a `CODE` sorokban javítsd.

### Gombok röviden

| Hol | Gomb | Mit csinál |
|---|---|---|
| EPVI | `:debug` BASIC soron | EPBA, a program elejéről, a kért sor kijelölve |
| EPVI | `:debug` `CODE` vagy `USR` soron | a program elfut a hívásig, utána EPZ80 |
| EPBA | **F5** / **F6** / **F7** | lépés / átlépés / futás |
| EPBA | **G** | futás a kijelölt sorig |
| EPBA | **A** | egy `USR` soron: be a gépi kódba (EPZ80) |
| EPBA | **E** | vissza az EPVI-be, az aktuális sorra |
| EPZ80 | **F5** / **F6** / **F7** | lépés / átlépés / futás |
| EPZ80 | **E** | vissza oda, ahonnan jöttél (EPVI: a hívás utáni sor; EPBA: ugyanígy) |
| EPZ80 | **ESC** | vissza eredmény nélkül: a következő `:debug` a hívás előtt áll meg |

Ha az EPZ80-ból a kód vége előtt lépsz vissza (**E** a `RET` előtt, vagy
**ESC**), az EPBA a hívás sora elé áll, és kiírja ezt. Ott az **F5**
egyszerűen lefuttatja a kódot, az **A** újra megnyitja az EPZ80-ban.

### Korlátok

* Csak a memória 0. lapja (16 KB) megy át a két program között: a `CODE`
  és az `ALLOCATE` ide teszi a kódot. A 0000h–00FFh rész egyik irányban
  sem változik.
* A BASIC állapotát az EPBA a program újrafuttatásával állítja vissza.
  Amit ez nem tud megismételni: közben kívülről változó fájlok, az óra, a
  billentyűk pillanatnyi állapota (a `JOY` és az `INKEY$` értékét az EPBA
  feljegyzi, azokat visszajátssza).
* Az EPZ80-ban a BASIC képernyője nem látszik; a gépi kódban nyitott EXOS
  csatornák visszatéréskor bezárulnak.
* Ha a program a hívás előtt adatot kér (`INPUT`), a kérdés megjelenik, és
  a válasz után megy tovább a hívásig. Ha a program a hívás előtt véget
  ér, az EPBA maga jelenik meg, és megmondja, miért nem jutott el odáig.
* 128 KB-on is működik, de lassabb, és egy nagyobb (például grafikus)
  program második lapja már nem fér el: ezt az EPBA kiírja.

Az EPBA saját kézikönyve a BASIC részt, az EPZ80 kézikönyve a gépi kódos
debuggert írja le részletesen; mindkettő erre a fejezetre hivatkozik.

## 7. Tudnivalók és korlátok

* A CR LF sorvégű (DOS) fájlok sorvége megmarad, mentéskor visszakerül. A
  fájl végére mentéskor mindig kerül sorvég (az üres pufferből üres fájl lesz).
* Egy puffer legfeljebb kb. 63 KB (65 280 bájt) szöveget tárol (128 KB-on
  25 KB-ot, egyszegmenses puffer kb. 12 KB-ot). Nagyobb fájl 256 KB-tól
  részekben szerkeszthető (legfeljebb 60 rész, kb. 1,4 MB, ha van elég
  memória). 128 KB-on a betöltés a vége előtt megáll (`E: Text buffer
  full`): ilyenkor ne mentsd el ugyanazon a néven.
* A visszavonási napló pufferenként 16 KB (128 KB-on 6 KB, egyszegmenses
  puffernél 3 KB), ezért nagyon nagy változtatásoknál csak a legutóbbi lépések
  vonhatók vissza. Egy ennél nagyobb parancs (128 KB-on például `dG` egy 12
  KB-os fájlon, vagy egy több ezer cserét végző `:s`) egészében nem vonható
  vissza; ilyenkor az `u` ezt írja: `Older changes lost: undo log full`.
* A regiszterek együtt 15 KB-ot tárolnak (128 KB-on kb. 3,7 KB-ot). Ennél nagyobb másolásnál
  üzenetet kapsz.
* Egy makró legfeljebb 254 billentyű, és a `.` is legfeljebb 254 billentyűs
  változtatást ismétel meg.
* A reguláris kifejezésből hiányzik a `\%(` és a `\n`; az ismétlésszám
  (`\{n,m}`) csak 256 KB-tól, egy elem után működik (csoport után nem), és
  mindig mohó (a `\{-n,m}` is). Egy találat nem nyúlhat át a következő sorba. Legfeljebb 8
  csoport lehet egymásba ágyazva (egymás után akármennyi, de csak az első 9
  kap számot). Egy sokszor ismétlődő csoporthoz (`\(\w\+ \)*` egy hosszú
  soron) a program a szöveg szabad helyét használja veremnek: ha ez kevés
  (majdnem tele puffer, vagy egy 30 KB-nál nagyobb fájl kis hézaggal), a
  csoport csak kb. ötször ismétlődhet, utána a minta ott nem talál.
* A kiemelés (hlsearch) és a sortördelés lassítja a képernyő frissítését:
  sok találatnál a gépelés kb. kétszer annyi ideig rajzol. Ha zavar,
  `:noh` vagy `:set nohls`.
* A live grep legfeljebb 36 találatot listáz (soronként egyet, a sor első
  250 karakterében). Pontosabb minta kevesebb találatot ad.
* Blokkos módban a `$` csak az `A`-nál számít (minden sor végéhez fűz). A
  kiemelés és a többi blokkművelet oszlopai a két sarokból jönnek.
* Legfeljebb 2 ablak lehet (egymás alatt vagy egymás mellett).
* A `:w név` kérdés nélkül felülírja a meglévő fájlt (a vim ilyenkor `E13`
  üzenettel megáll, és `!`-t kér). A `:w >> név` (hozzáfűzés) nincs benne.
* A lapozás (`Ctrl-F`, `Ctrl-B`, `Ctrl-D`, `Ctrl-U`) megtartja a kurzor
  oszlopát, mint a Neovim. A vim alapbeállítással a sor első nem üres
  karakterére ugrik.
* A `:bd` és a `:e! név` a régi puffert felszabadítja, hogy a memóriája
  az új fájlé legyen. A vim ilyenkor a listában hagyja (a `:b1` vagy a
  `Ctrl-^` újra megnyitja): az EPVI-ben ehhez újra meg kell nyitni a fájlt
  (`:e név`).
* A fájlfa panel (`:tree`) csak lemezen működik, egy könyvtárból legfeljebb
  200 nevet, összesen legfeljebb 250 sort mutat, és a fájlokat csak
  megnyitja (átnevezni, törölni nem tud: ehhez ott az EPBASH `mc`).
* Az operátor utáni `v` / `V` (a mozgás típusának kényszerítése, például
  `dVw`) nincs benne.
* Egy operátor, amelynek mozgása egy becsukott behajtásba visz (`gU3G`,
  `3dw` a behajtáson), nem mindig terjed ki az egész behajtott részre, mint
  a vimben.
* 256 KB-tól a szöveg vezérlőkarakterei (0–31) és a 127 fölötti bájtjai
  más képpel látszanak, mint az EXOS betűkészletében, mert ezek helyén vannak
  a kiemelés vastag és színes betűi.
* A `d3$` az utolsó soron az utolsó sor végéig töröl (a vim ilyenkor nem
  csinál semmit).
* Behajtásból legfeljebb 40 lehet, nem ágyazhatók egymásba, és csak kézzel
  (`zf`) készülnek. Egy kézzel írt tartomány (`:1,5d`) nem terjed ki a
  behajtott részre. Ha a két ablak ugyanazt a puffert mutatja, a
  behajtások mindkettőben ugyanúgy nyitva vagy csukva vannak.
* Az incsearch a nagy (kb. 32 KB fölötti, háromszegmenses) pufferben nem
  működik, mert ott túl lassú lenne.
* A diff a két fájl soraiból 16 bites lenyomatot képez: két különböző sor
  nagyon ritkán egyformának számíthat. Együtt legfeljebb 8192 sort vet össze.
  Ha a két fájl nagyon eltér (több mint kb. 120 eltérő sor egy szakaszon),
  az eredmény helyes, de nem mindig a legrövidebb. Legfeljebb 426 eltérő
  blokkot és 400 módosított sort jelöl külön; a többi egybe kerül, illetve
  egészen kék lesz. Egy `do` / `dp` blokk legfeljebb 16 KB lehet (8 KB fölött
  nem vonható vissza), és a sor eltérő részét a program a sor első 250
  karakteréig keresi.
* Az Enterprise karakterkészletében a `#` helyén `£` áll: a képernyőn ez
  látszik, de a billentyű ugyanúgy működik (`:b#`, `:e #`, `#` keresés). A
  `Ctrl-^` nem minden billentyűzetkiosztáson ad kódot, ilyenkor `:b#`.
* A `ts` csak 2 hatványa lehet
  (1, 2, 4, 8, 16), és a beállítások minden pufferre egyszerre érvényesek.
* Nagy fájlon a nagyon nagy változtatások visszavonásához a 16 KB-os napló
  kevés lehet (például `dG` egy 60 KB-os fájlon nem vonható vissza), és egy
  regiszterbe legfeljebb 15 KB másolható.
* A gyors gépelés hosszabb műveletek közben sem vész el, mert a programnak
  saját billentyűpuffere van, de ez legfeljebb 16 billentyűt tárol.
* A `Ctrl-A` / `Ctrl-X` hexa számai 16 bitesek (`0xffff` után `0x0000`), a
  `0b` (bináris) alakot nem ismeri.
* Legfeljebb 32 puffer lehet nyitva egyszerre.
* A vizuális `.` blokkos kijelölésnél a billentyűket ismétli. Egy soron
  belüli `v` után a `.` a sor végénél megáll (a vim ilyenkor a sorvéget is
  törölheti).
* A `gd` csak az aktuális fájlban keres, és egy assembly címke definíciója
  csak a sor elején állhat. A hibalista legfeljebb 20 hibát olvas.
* Swap fájl legfeljebb 6 fájlhoz készül egy futás alatt, és a nagy (kb.
  32 KB fölötti, háromszegmenses) pufferekhez nem. Az írása közben leütött
  billentyűk nem vesznek el (256 bájtonként olvassa a billentyűzetet).

## 8. Német Enterprise 128

Az EPVI a német Enterprise 128-on (német EXOS vagy BRD bővítő ROM) is
ugyanúgy működik, mint az angolon. Ebben a fejezetben az van, amiben a
német gép más.

### Mivel próbáltuk

Emulátorban (ep128emu), az emulátor saját német ROM-készleteivel, valódi
német gépen nem:

| EXOS | Bővítő | Memória |
|---|---|---|
| EXOS 2.1 | BRD a 4. szegmensben, BASIC az 5.-ben | 128 KB |
| EXOS 2.3.2 | BRD a 4. szegmensben | 256 KB |
| német EXOS 2.4 | BRD a 43. szegmensben | 1 MB |

Lemezről is (német EXDOS 1.4). A 21 funkcióteszt mindegyik készleten
átment, a vim-összevetés 1018 esete a német EXOS 2.4-en ugyanazt adta, mint
az angol gépen, és a lemezes tesztek képei egyeztek az angoléval.

### A jelek a képernyőn

Az EPVI induláskor a gép betűkészletét veszi át. A német betűkészletben a
`@ [ \ ] { | } ~` helyén `§ Ä Ö Ü ä ö ü ß` van. Ezeket (és a fordított
aposztrófot) az EPVI a saját, angol alakjával rajzolja, mert vim
parancsokhoz, reguláris kifejezésekhez és programokhoz ez kell (az 1.19.1-től).

A 23h kódot az 1.20.5-től ismét a gép saját jelével rajzolja: az angol és a
magyar gépen ez a `£`, a német gépen a `#`. Az Enterprise 128 minden
programja (IS-BASIC, EPBASH, EPZ80, EPBA) így mutatja, ezért ugyanaz a
fájl mindenhol ugyanúgy néz ki. A SHIFT+3 ezt a kódot írja be. Linuxon
ugyanez a bájt `#`-ként látszik. A vim parancsai ugyanúgy működnek: a `£`
billentyű a `#` keresés, `:b£` a másik puffer, egy `£`-tal kezdődő sor
egy shell-szkriptben megjegyzés.

Ennek következménye: egy német szöveg umlautjai a képernyőn
`{ | } ~ [ \ ]` jelként jelennek meg. A fájlba ugyanaz a bájt kerül, mint
amit a német gép többi programja ír, tehát a szöveg nem romlik el.

### Jelek és billentyűk

A billentyűzetet az EXOS olvassa, ezért a német kiosztás érvényes. A
programozáshoz kellő jelek így gépelhetők:

| Jel | Gomb | Jel | Gomb |
|---|---|---|---|
| `{` | `ä` | `[` | `Shift-ä` (`Ä`) |
| `}` | `ü` | `]` | `Shift-ü` (`Ü`) |
| `\|` | `ö` | `\` | `Shift-ö` (`Ö`) |
| `~` | `ß` | `@` | `Shift-3` (`§`) |
| `^` | `Shift-#` | fordított aposztróf | `Shift-´` |
| `:` | `Shift-.` | `;` | `Shift-,` |
| `/` | `Shift-7` | `=` | `Shift-0` |
| `<` `>` | az `Y` melletti gomb (magában `>`, Shifttel `<`) | `-` `_` | a pont melletti gomb |

### Z és Y

A `Z` és az `Y` a felirata szerint működik, `Ctrl`-lal együtt is: a
`Ctrl-Y` (egy sorral fel görget) a német `Y` gombbal megy, ami az angol
gépen a `Z` helyén van.

### A programban eltérő billentyűk

* A `Ctrl`-lal együtt lenyomott jelgombok az angol gép kódjait adják (ez az
  EXOS tulajdonsága). A `Ctrl-^` (váltás az előző pufferre) ezért a `ß`
  melletti `´` gombbal megy: `Ctrl-´`.
* A betűs `Ctrl` parancsok (`Ctrl-F`, `Ctrl-B`, `Ctrl-D`, `Ctrl-U`,
  `Ctrl-R`, `Ctrl-W`, `Ctrl-V`, `Ctrl-A`, `Ctrl-X` stb.) a felirat szerinti
  betűvel mennek.
* A `{` és `}` (bekezdésnyi ugrás) az `ä` és `ü` gomb, a `~` (kis- és
  nagybetű csere) a `ß`, a `[[` `]]` `[(` stb. a `Shift-ä` és `Shift-ü`.
* A többi gomb (kurzorgombok, ESC, TAB, DEL, ERASE, funkciógombok) ugyanaz.

### Magyar EXOS

A magyar EXOS (2.4) betűkészlete az ASCII részen (32–127) az angollal
azonos, ott ez a kérdés nem merül fel.

## 9. Forrás, fordítás és tesztek

A forrás a mellékelt `epvi.bundle` git bundle-ben van:

    git clone epvi.bundle epvi
    cd epvi
    ./build.sh            # -> build/epvi.com

A fordításhoz sjasmplus 1.24 és python3 kell. Ha az `sjasmplus` nincs a
PATH-ban, add meg így: `SJASMPLUS=/út/a/sjasmplus ./build.sh`. A build
azonosítót a `build.sh` a git-ből veszi.

Felépítés: a program első 16 KB-ja a 0. lapon fut. A többit az EXOS a
betöltéskor két saját szegmensbe tölti. Az egyikben a bővített kód van, ez a
3. lapon fut (0xC000-tól). A másikban a súgó, az ex parancsok táblája, a
karakterkészlet és a képernyő másolata (rajzoláskor ez van a 3. lapon, a
videómemória a 2. lapon), valamint a regiszterek, a `.` és a makró
billentyűi; több memóriánál ez utóbbiak saját szegmenst kapnak. Induláskor a
program az összes szabad szegmenst lefoglalja. Minden puffernek egy vagy két
saját szegmense van az 1–2. lapon: a szöveg (gap buffer) és egy 256 bájtos
fejléc, ahová a háttérbe kerülő puffer állapota mentődik. Egy nagy puffer
szövege 3–4 szegmensben van (`src/vbuf.asm`): a gap legfeljebb 4 KB, és az
1–2. lapon mindig a gap körüli két szegmens látszik (legalább 6 KB a kurzor
mindkét oldalán). A távoli szöveget a program darabonként olvassa az 1. lapon
át, vagy odaviszi a gapet. A visszavonási
napló vagy egy harmadik saját szegmensben van (ezt a 3. lapra kapcsolja be a
program, amikor írja vagy olvassa), vagy 128 KB-on a szöveg szegmenseinek
végén.

**Kiegészítő kód (1.15).** 256 KB-tól az újabb funkciók kódja egy
harmadik szegmensben fut (`src/x_main.asm`: `x_syn`, `x_excmd`, `x_lab`,
`x_qf`, `x_bas`, `x_swap`, `x_vdot`). A `build.sh` ezt külön fordítja
(`build/epvi_x.bin`, 0xC000-ra), és az `EPVI.COM` végére fűzi; az EXOS ezt
a részt nem tölti be. Induláskor a program a fájl végéről olvassa be egy
saját szegmensbe: előbb az EPBASH által átadott útvonalról, aztán az
alapértelmezett lemezről (`EPVI.COM`), végül `FILE:EPVI.COM`-ból, és a
verziószámmal ellenőrzi. A hívások a diff szegmensén keresztül mennek
(`src/x_dx2.asm`); a `tools/segcheck.py` ezt a szegmenst is ellenőrzi.
Az 1.18-tól egy második kiegészítő szegmens is van (`src/x2_main.asm`:
`x_tree`, `x_khelp` és a `tools/mkkhelp.py`-vel készülő `src/khelp.inc`),
`build/epvi_x2.bin`, az első után fűzve; a beolvasás a kettőt egyben,
az 1. és 2. lapra olvassa. Az első szegmensből a `fx2` hívja.
Az 1.21.1-től van egy harmadik rész is (`src/x3_main.asm`: az UTF-8 kód
és a gyors betöltő és mentő ciklus), `build/epvi_x3.bin`, a második után
fűzve. A súgószegmens regiszterterületére töltődik (`YANK_B`-től), mert
256 KB felett a regiszterek saját szegmenst kapnak, így ez a rész ott
szabad. A `far3` hívja, a második szegmens rövid átjáróin keresztül.
Az 1.19-től itt van a gyors sorkirajzolás is (`src/x_blit.asm`: csak a
sor megváltozott oszlopai, kibontott ciklussal; a képernyőadat-szegmens
közben az 1. lapon van), az első szegmensben pedig a gyors sorépítés
(`src/x_rrow.asm`) és a diff mód rajzolási segédjei (`src/x_dm.asm`).

Az ugráslista, a `:set` értelmezése, a hexa Ctrl-A és a `:g` + `:normal`
a bővített kódban van (`src/x_more4.asm`), a lemezes TAB-kiegészítés a súgó
szegmensében fut (`src/x_more3.asm`, minden gépen). A regex motor
(`src/x_rx.asm`, csoportokkal) szintén a súgó szegmenséből fut; a mély
rekurzióhoz (ismételt csoport) a szöveg gapjét használja veremnek, ha az
legalább 1,5 KB, és az első karakterekből bittérképet számol, hogy a
keresés gyorsan átugorja a reménytelen helyeket. A `:sort` a diff mellett (`src/x_sort.asm`, 256 KB-tól), a behúzás és
az `EPVI.RC` beolvasása a 0. lapon (`src/p0t.asm`). Az emulátoros tesztek
EXDOS-szal és lemezképpel is futtathatók: az `EP_DISK=lemez.img` környezeti
változó betölti az EXDOS ROM-ot és a képet, az `EP_NOFIO=1` elhagyja a `FILE:`
eszközt (így a valódi géphez hasonlóan a lemez az alapértelmezett eszköz).

A diff kódja (`src/x_diff.asm`) a súgó szegmensének végén van, és onnan, a
3. lapról fut (a `src/p0d.asm` váltja a 3. lapot a bővített kód és e között).
Ez a rész nagy gépen szabad, mert ott a regiszterek saját szegmenst kapnak.
A sorok lenyomatai és a Myers-algoritmus nyomkövetése két ideiglenes
szegmensben vannak (2. és 1. lap), az eredmény (a blokkok listája) a súgó
szegmensében marad. A függőleges osztásnál mindkét ablak a teljes sort
rajzolja, de a másik ablak felét a képernyő másolatából veszi át
(`vs_merge` a `src/draw.asm`-ban).

A `test/` mappában vannak az emulátoros tesztek (`t*.src`, az elvárt
kimenetek a `test/expect` mappában). A futtatásukhoz a `tools/run.sh` és a
`tools/check.sh` kell. Német géppel (1.19.1-től): a `test/ephl.cpp` futtató
`EP_EXOS` (EXOS ROM fájl), `EP_ROMS` (`fájl:szegmens,...`, a BASIC helyett)
és `EP_EXDOS` (EXDOS ROM) környezeti változót ismer, a `tools/gen.py`
`EP_KB=de` mellett a német billentyűzet gombjait nyomja (a `Ctrl`-os jelek
angol helyen), az `EP_BOOTW` a betöltés előtti várakozás (képkocka), a
`tools/run.sh` a `HARN` változóban kapja a futtatót. Például:
`EP_KB=de EP_EXOS=exos21.rom EP_ROMS=brd.rom:04,basic21.rom:05 EP_RAM=128 tools/check.sh t40`.

### Dokumentáció generálása: `docs.sh`

A `docs.sh` három nyomtatható PDF-et készít a repó forrásaiból:

    ./docs.sh

| Forrás | Elkészült PDF | Tartalma |
|---|---|---|
| a `README.md` fejezetei, `docs/gyors_kezdes.md`, `docs/kezikonyv_eleje.md`, `docs/kozos.md`, `docs/kepek/*.png` (a `tools/mkmanual.py` rakja össze, a `tools/pdfpages.py` olvassa ki az oldalszámokat) | `build/docs/epvi_kezikonyv.pdf` | **a kézikönyv** (kb. 80 oldal): kattintható tartalomjegyzék oldalszámokkal, gyors kezdés nyolc lépésben képekkel, első lépések, indítás, képernyő, módok, a teljes funkciólista a használattal és képernyőképekkel, többfájlos projektek lépésenként képekkel (a képek a `test/doc12.src` és `doc12b.src` lemezes shell-futásából), BASIC és gépi kód együttes hibakeresése (a képek az EPBA `test/kortest.py` SD kártyás futtatójával, `test/doc13.py`), tudnivalók és korlátok, függelékben a változások. A borítón a forrás build száma és git azonosítója. |
| `docs/regex_puska.html` | `build/docs/EPVI_regex_puska.pdf` | a keresés és a csere reguláris kifejezései két oldalon (`/`, `?`, `:s`, csoportok, példák) |
| `docs/epvi_gyorstalpalo.html` | `build/docs/epvi_gyorstalpalo.pdf` | vim / EPVI gyorstalpaló két oldalon: módok, mozgás, szerkesztés, kijelölés, keresés, regiszterek, makrók, ablakok |

A kézikönyv szövege a README-ből jön, így mindig a teljes, friss
funkciólistát tartalmazza; a képek a `docs/kepek/` mappában vannak. A
képernyőképeket a `test/doc2.src` … `test/doc5.src` forgatókönyvek készítik
az emulátorban (`EP_RAM=1024 tools/run.sh test/doc5.src`, a képek a
`run/doc5/` mappába kerülnek), a `:run` képeit a `test/run_bash.src` (az
EPBASH lemezképével). A kézikönyvhöz Python 3 is kell (külön csomag nem).

A PDF-ek a `build/docs/` mappába kerülnek (a `build/` nincs a gitben, ezért a
szkript bármikor újra lefuttatható). A szkript a fájlok nevét ki is írja.
Ehhez Chrome vagy Chromium kell, fejléc és lábléc nélküli fejetlen (headless)
nyomtatással; a szkript magától keresi a `google-chrome`,
`google-chrome-stable`, `chromium` és `chromium-browser` parancsot, más
böngészőt a `BROWSER=...` változóval adhatsz meg, például
`BROWSER=chromium ./docs.sh`. A szép betűkhöz a DejaVu betűkészlet kell
(Manjarón `ttf-dejavu`, Debianon és Ubuntun `fonts-dejavu`).
A kézikönyvet a szkript kétszer nyomtatja: az első PDF-ből a
`tools/pdfpages.py` (python3 + `pypdf`) kiolvassa, melyik cím melyik oldalon
van, a második nyomtatás ezeket az oldalszámokat írja a tartalomjegyzékbe
(a címek és az oldalszámok kattinthatók), végül ellenőrzi, hogy semmi nem
csúszott el.

Összevetés a valódi vimmel: `python3 tools/vdiff.py test/vdiff/c2.txt [nevek]`
ugyanazokat a billentyűket lefuttatja az EPVI-ben (emulátorban) és a vimben,
majd összeveti a mentett fájlokat. Egy sor: `név|fájl|billentyűk`, a `|||`
várakozást tesz a billentyűk közé (hosszú műveletek után).
