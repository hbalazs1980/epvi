# EPVI 1.0 – vim-szerű szövegszerkesztő Enterprise 128-ra

Az EPVI egy kis, gyors, vi/vim stílusú szövegszerkesztő az Enterprise 128-hoz.
80 oszlopos szöveges képernyőn fut, Z80 assemblyben készült (EXOS 5-ös típusú
.COM program, kb. 11 KB). A felülete angol, mint a vimé.

![Indulás](kepek/welcome.png)

## Indítás

Másold az `EPVI.COM` fájlt az SD kártyára (vagy lemezre), majd BASIC-ből:

    LOAD "EPVI.COM"

Fájlnevet indításkor nem lehet megadni, ezért a fájlt a programon belül nyisd meg:

    :e LEVEL.TXT

Eszköz nélküli név az alapértelmezett eszközt használja (lemez/SD). Megadhatsz
eszközt is, például `:e file:hello.c` az emulátor FILE: eszközén.
Kilépés: `:q` (vagy `:wq`, `ZZ`), ekkor visszakerülsz a BASIC-be.

**Memória:** 128 KB-os gépen működik. Ha 3 szabad szegmens van, 32 KB szöveg
fér el, 2 szabad szegmensnél 16 KB.

## Futtatás emulátorban (ep128emu)

Csak az `EPVI.COM` kell, a README és a bundle nem.

1. Másold egy saját mappába, például `~/ep128emu/games/epvi/`. Ide tedd a
   szerkeszteni kívánt szövegfájlokat is.
2. Indítsd az emulátort erre a mappára: `ep128 ~/ep128emu/games/epvi`
3. BASIC-ben: `LOAD "FILE:EPVI.COM"`

Az emulátorban mindig írd a fájlnév elé, hogy `FILE:`, például
`:e FILE:proba.txt` vagy `:w FILE:proba.txt`. Enélkül az alapértelmezett
eszköz, a kazetta lenne használatban. A valódi gépen az SD kártyáról ez az
előtag nem kell.

## Módok

* **Normál mód** (indításkor): parancsok és mozgások.
* **Beszúró mód**: `i a I A o O` (és `s S C c...`) után gépelhetsz, `ESC` visz vissza.
* **Felülíró mód**: `R`.
* **Parancssor**: `:` (ex parancsok), `/` és `?` (keresés).

![Szerkesztés sorszámokkal](kepek/edit.png)

## Billentyűk

| Csoport | Billentyűk |
|---|---|
| Mozgás | `h j k l` és a nyilak, `w b e W B E` szavak, `0 ^ $` sor eleje/vége, `gg G` első/utolsó sor, `5G` vagy `:5` az 5. sor, `H M L` képernyő teteje/közepe/alja |
| | `f F t T` + karakter, `;` `,` ismétlés, `{ }` bekezdés, `%` zárójelpár |
| Lapozás | SHIFT+fel/le vagy `Ctrl-F`/`Ctrl-B` egy oldal, CTRL+fel/le vagy `Ctrl-D`/`Ctrl-U` fél oldal, `Ctrl-E`/`Ctrl-Y` egy sor, CTRL+bal/jobb szavanként |
| Beszúrás | `i a I A o O`, `R` felülírás. Beszúró módban működik az ERASE, DEL, a nyilak, a TAB és az ENTER. |
| Szerkesztés | `x X D C s S Y`, `r` + karakter, `J` sorok összefűzése, `~` kis/nagybetű, `u` visszavonás, `Ctrl-R` újra |
| Operátorok | `d c y > <` + mozgás, például `dw d$ c3w y2j dG >}`; `dd cc yy >> <<` egész sorok (`3dd`); `p P` beillesztés |
| Keresés | `/szöveg` előre, `?szöveg` hátra, `n N` következő/előző, `*` és `#` (a gépen `£`) a kurzor alatti szó |
| Csere | `:s/régi/új/` az aktuális sorban, `:%s/régi/új/g` az egész fájlban |
| Számláló | a parancs elé írható: `3j 5x 2dd 4p 10G` |
| Egyéb | `Ctrl-G` fájlinfó, `Ctrl-L` újrarajzolás, `:help` súgóoldal |

![Csere után](kepek/subst.png)

## Ex parancsok

| Parancs | Jelentés |
|---|---|
| `:w` / `:w név` | mentés (másik névre mentve a puffer módosított marad) |
| `:e név` / `:e!` | fájl megnyitása / a mentett változat visszatöltése |
| `:r név` | fájl beolvasása a kurzor alá |
| `:wq` `:x` `ZZ` | mentés és kilépés (`:x` és `ZZ` csak változás esetén ment) |
| `:q` / `:q!` `ZQ` | kilépés / kilépés mentés nélkül |
| `:new` | új, üres puffer |
| `:f név` | a fájlnév beállítása |
| `:set nu` / `:set nonu` | sorszámok be/ki |
| `:help` | súgó (bármely billentyű visszavisz) |

![Súgó](kepek/help.png)

## Tudnivalók és korlátok

* A CR LF sorvégű (DOS) fájlok sorvége megmarad, mentéskor visszakerül. A fájl
  végére mentéskor mindig kerül sorvég.
* A visszavonási napló 8 KB, ezért nagyon nagy változtatásoknál (például több
  ezer bájtos beillesztés) csak a legutóbbi lépések vonhatók vissza.
* A vágólap (yank) legfeljebb kb. 6 KB. Ennél nagyobb másolásnál üzenetet kapsz.
* A keresés és a csere sima szöveggel dolgozik, reguláris kifejezés nincs.
* Nincs még `.` ismétlés, vizuális mód, makró és több puffer.
* A hosszú sorok vízszintesen görgetnek (nincs sortördelés).
* A gyors gépelés nem vész el hosszabb műveletek közben sem (saját billentyűpuffer).

## Forrás és fordítás

A forrás a mellékelt `epvi.bundle` git bundle-ben van:

    git clone epvi.bundle epvi
    cd epvi
    SJASMPLUS=/út/a/sjasmplus ./build.sh     # -> build/epvi.com

Fordításhoz sjasmplus 1.24 kell. A `tools/` és a `test/` mappában vannak az
emulátoros (ep128emu) tesztek szkriptjei.
