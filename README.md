# EPVI 1.2 – vim-szerű szövegszerkesztő Enterprise 128-ra

Az EPVI egy kicsi és gyors szövegszerkesztő az Enterprise 128-hoz, a vi/vim
mintájára. 80 oszlopos szöveges képernyőn fut. Z80 assemblyben készült, és
EXOS 5-ös típusú .COM program (kb. 34 KB). A felülete angol, ahogy a vimé is.
Akinek a vim a kezében van, azonnal tudja használni.

![Indulás](kepek/welcome.png)

## Tartalom

1. Indítás (valódi gépen és emulátorban)
2. A képernyő
3. Módok
4. Teljes funkciólista: mozgás, görgetés, beszúrás, szerkesztés, operátorok,
   szövegobjektumok, vizuális mód, keresés, makrók, jelek, ex parancsok,
   pufferek, ablakok, beállítások
5. Tudnivalók és korlátok
6. Forrás, fordítás és tesztek

---

## 1. Indítás

### Valódi gépen (SD kártya, lemez)

Másold az `EPVI.COM` fájlt a kártyára, majd BASIC-ből add ki ezt:

    LOAD "EPVI.COM"

Fájlnevet indításkor nem lehet megadni, ezért a fájlt a programon belül nyisd meg:

    :e LEVEL.TXT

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

### Memória

128 KB-os gépen fut, és minden szabad memóriát kihasznál. Egy puffer
(megnyitott fájl) egy vagy két 16 KB-os szegmenst kap: kettővel legfeljebb kb.
25 KB, eggyel kb. 12 KB szöveget tárol. Minden puffernek saját visszavonási
naplója van a saját szegmensében (6 KB, illetve 3 KB).

* **128 KB:** az első fájl két szegmenst kap. Egy második fájlnak a program
  szükség esetén elvesz egy szegmenst egy kisebb (12 KB alatti) puffertől.
  Így két-három kisebb fájl lehet nyitva egyszerre.
* **Több memória:** annyi puffer lehet nyitva, amennyi belefér, legfeljebb
  64. Egy 1 MB-os gépen kb. 29, egy 1,6 MB-os gépen kb. 47 nagy (25 KB-os) fájl, kisebbekből több.
* Ha egy egyszegmenses puffer megtelik, és van szabad szegmens, a program
  magától hozzáad egy másodikat.

## 2. A képernyő

24 sor szöveg és egy státuszsor (osztott képernyőnél lásd az Ablakok
részt). A státuszsor részei:

* **Bal oldalt** az üzenetek. Ha nincs üzenet, a mód látszik (`-- INSERT --`,
  `-- VISUAL --`, `recording @a`). Normál módban itt van a **build azonosító**
  is, például `EPVI 1.2  build 11  git 1a2b3c4`: a verzió, a build száma (a git
  commitok száma) és a commit rövid azonosítója. Ha a forrás a commit óta
  változott, `+` jel áll a végén. Induláskor ugyanez látszik, a `:help`
  emlékeztetővel.
* **A 47. oszloptól** a fájl neve, és `[+]`, ha módosult.
* **A 69. oszloptól** a kurzor helye: `sor,oszlop`.

A szöveg alatti üres sorokat `~` jelzi. A hosszú sorok vízszintesen
görgetnek, sortördelés nincs. A `:set nu` sorszámokat mutat.

## 3. Módok

| Mód | Belépés | Kilépés |
|---|---|---|
| Normál | induláskor, illetve ESC | |
| Beszúró | `i a I A o O gi s S c C` | ESC |
| Felülíró | `R` | ESC |
| Vizuális (karakter / sor) | `v` / `V`, `gv` | ESC, vagy újra `v` / `V` |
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
| `5|` | az 5. oszlop |
| `+` ENTER / `-` | a következő / előző sor első nem üres karaktere |
| `_` | a sor első nem üres karaktere (számlálóval lejjebb) |
| `gg` / `G` / `5G` / `:5` | első sor / utolsó sor / 5. sor |
| `H M L` | a képernyő teteje, közepe, alja |
| `f F t T` + karakter | karakterre ugrás a sorban (`t`/`T`: elé) |
| `;` `,` | az előző `f/t` ismétlése előre / visszafelé |
| `{` `}` | előző / következő bekezdés |
| `%` | a zárójel párja: `( ) [ ] { }` |
| `` `a `` / `'a` | ugrás az `a` jelre / a sorára |
| ` `` ` / `''` | vissza oda, ahonnan az utolsó nagy ugrás indult |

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

Beszúró módban ezek működnek:

| Billentyű | Hatás |
|---|---|
| ERASE / DEL | törlés balra / jobbra (sor elején összefűz) |
| nyilak | mozgás |
| TAB, ENTER | tabulátor, új sor (`:set ai` esetén behúzással) |
| `Ctrl-W` | a kurzor előtti szó törlése |
| `Ctrl-U` | törlés a sor elejéig |
| `Ctrl-T` / `Ctrl-D` | a sor behúzása / a behúzás csökkentése |
| `Ctrl-R "` | a regiszter tartalmának beszúrása |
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
| `Ctrl-A` / `Ctrl-X` | a kurzornál vagy utána álló szám növelése / csökkentése (`10 Ctrl-A`) |
| `p` / `P` | beillesztés a kurzor után / elé (soros szövegnél alá / fölé) |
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

### Keresés

| Billentyű | Hatás |
|---|---|
| `/szöveg` / `?szöveg` | keresés előre / hátra (a fájl végén körbefordul) |
| `n` / `N` | következő / előző találat |
| `*` / `#` | a kurzor alatti szó keresése egész szóként, előre / hátra (a gépen a `#` a `£` billentyű) |

A keresés sima szöveggel dolgozik. `:set ic` esetén nem számít a kis- és
nagybetű, `:set scs` mellett viszont mégis számít, ha a minta nagybetűt
tartalmaz.

### Makrók

| Billentyű | Hatás |
|---|---|
| `qa` … `q` | a leütött billentyűk felvétele az `a` regiszterbe (`a`–`z`) |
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
| `:s/régi/új/[g][i][I]` | csere a soron vagy a tartományon. `g` = mind, `i` / `I` = a kis- és nagybetű nem számít / számít. Az új szövegben `&` a megtalált szöveg, a `\/` perjel. |
| `:%s/a/b/g` | csere az egész fájlban |
| `:&` / `:&&` | az utolsó csere ismétlése (`&&`: ugyanazokkal a jelzőkkel) |
| `&` / `g&` | normál módban: az utolsó csere a mostani soron / az egész fájlon |
| `:g/minta/parancs` | a parancs végrehajtása minden sorban, amelyben a minta szerepel, például `:g/TODO/d`, `:g/x/s/a/b/` |
| `:g!/minta/parancs`, `:v/minta/parancs` | ugyanez azokban a sorokban, amelyekben nem szerepel |
| `:u` / `:red` | visszavonás / újra |

**Fájlok:**

| Parancs | Hatás |
|---|---|
| `:w` / `:w név` | mentés. Ha még nincs neve a puffernek, a név megmarad. Más névre mentve a puffer módosított marad. |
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
| `:h` `:help` | súgó, két oldal (bármely billentyű: következő oldal, ESC: vissza) |

Hosszabb nevek is működnek: `:write`, `:quit`, `:edit`, `:read`, `:delete`,
`:yank`, `:join`, `:move`, `:copy`, `:global`, `:vglobal`, `:substitute`,
`:put`, `:undo`, `:redo`, `:update`, `:saveas`, `:buffer`, `:buffers`,
`:files`, `:bnext`, `:bdelete`, `:split`, `:close`, `:only`, `:wall`,
`:qall`, `:exit`, `:noh`.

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
| `:bn` / `:bp` | a következő / az előző puffer |
| `:b#` `:e #` `Ctrl-^` | az előzőleg használt puffer |
| `:bd` / `:bd N` / `:bd!` | a mostani / az N. puffer bezárása (`!`: módosítva is) |

![Pufferlista](kepek/ls.png)

### Ablakok (osztott képernyő)

A képernyő két ablakra osztható. Fent 11, lent 11 sor szöveg látszik, mindkét
ablaknak saját státuszsora van (a fájl neve és a kurzor helye). Az aktív
ablak státuszsora kék. A legalsó sorban az üzenetek és a parancssor vannak.
A két ablak mutathat két különböző puffert, vagy ugyanazt két helyen: ilyenkor
a másik ablak is követi a változásokat.

| Parancs | Hatás |
|---|---|
| `:sp` / `:sp név` / `Ctrl-W s` | a képernyő kettéosztása (ugyanaz a puffer / a megadott fájl a felső ablakban) |
| `:new` / `Ctrl-W n` | kettéosztás, a felső ablakban új, üres puffer |
| `Ctrl-W w` `Ctrl-W W` `Ctrl-W p` | átlépés a másik ablakba |
| `Ctrl-W j` / `Ctrl-W k` (vagy le / fel nyíl) | az alsó / a felső ablakba |
| `:close` / `Ctrl-W c` | az aktív ablak bezárása |
| `:only` / `Ctrl-W o` | csak az aktív ablak marad |
| `:q` `Ctrl-W q` | két ablaknál az aktív ablak bezárása |

![Két ablak](kepek/split.png)

### Beállítások

| Parancs | Hatás |
|---|---|
| `:set nu` / `:set nonu` | sorszámok be / ki (`number`) |
| `:set ic` / `:set noic` | a kis- és nagybetű nem számít a keresésben (`ignorecase`) |
| `:set scs` / `:set noscs` | okos kis- és nagybetű: nagybetűs mintánál mégis számít (`smartcase`) |
| `:set ai` / `:set noai` | automatikus behúzás új sornál (`autoindent`) |

Egyszerre több is megadható: `:set nu ic scs`.

![Súgó 1. oldal](kepek/help1.png)

## 5. Tudnivalók és korlátok

* A CR LF sorvégű (DOS) fájlok sorvége megmarad, mentéskor visszakerül. A
  fájl végére mentéskor mindig kerül sorvég.
* Egy puffer legfeljebb kb. 25 KB szöveget tárol (egyszegmenses puffer kb.
  12 KB-ot). Ha egy fájl nem fér el, a betöltés a vége előtt megáll (`E: Text
  buffer full`): ilyenkor ne mentsd el ugyanazon a néven.
* A visszavonási napló pufferenként 6 KB (egyszegmenses puffernél 3 KB),
  ezért nagyon nagy változtatásoknál csak a legutóbbi lépések vonhatók vissza.
* Egyetlen regiszter (vágólap) van, 14 KB-os. Ennél nagyobb másolásnál
  üzenetet kapsz. A `"a`-szerű regiszternevet a program elfogadja, de nem
  veszi figyelembe.
* A makróregiszterek együtt kb. 500 billentyűt tárolnak, egy makró
  legfeljebb 254-et.
* A `.` legfeljebb 254 billentyűs változtatást ismétel meg.
* A keresés és a csere sima szöveggel dolgozik, reguláris kifejezés nincs.
* Legfeljebb 2 ablak lehet, csak vízszintes osztással (`:vsplit` nincs).
* Az Enterprise karakterkészletében a `#` helyén `£` áll: a képernyőn ez
  látszik, de a billentyű ugyanúgy működik (`:b#`, `:e #`, `#` keresés). A
  `Ctrl-^` nem minden billentyűzetkiosztáson ad kódot, ilyenkor `:b#`.
* Még nincs benne: blokkos vizuális mód (`Ctrl-V`), regiszternevek,
  sortördelés, reguláris kifejezés, függőleges osztás.
* A gyors gépelés hosszabb műveletek közben sem vész el, mert a programnak
  saját billentyűpuffere van.

## 6. Forrás, fordítás és tesztek

A forrás a mellékelt `epvi.bundle` git bundle-ben van:

    git clone epvi.bundle epvi
    cd epvi
    ./build.sh            # -> build/epvi.com

A fordításhoz sjasmplus 1.24 és python3 kell. Ha az `sjasmplus` nincs a
PATH-ban, add meg így: `SJASMPLUS=/út/a/sjasmplus ./build.sh`. A build
azonosítót a `build.sh` a git-ből veszi.

Felépítés: a program első 16 KB-ja a 0. lapon fut. A többit az EXOS a
betöltéskor két saját szegmensbe tölti. Az egyikben a bővített kód, a
makró- és a `.` puffer van, ez a 3. lapon fut (0xC000-tól). A másikban a
súgó és a 14 KB-os regiszter. Induláskor a program az összes szabad szegmenst
lefoglalja. Minden puffernek egy vagy két saját szegmense van az 1–2. lapon:
a szöveg (gap buffer), a visszavonási napló és egy 256 bájtos fejléc, ahová
a háttérbe kerülő puffer állapota mentődik.

A `test/` mappában vannak az emulátoros tesztek (`t*.src`, az elvárt
kimenetek a `test/expect` mappában). A futtatásukhoz a `tools/run.sh` és a
`tools/check.sh` kell.
