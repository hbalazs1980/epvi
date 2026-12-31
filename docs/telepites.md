## 1. Telepítés

Az EPVI egyetlen fájl: `EPVI.COM`. Minden, ami kell neki, benne van, a
súgó és a bővítő kód is. A beállításaidat egy külön, nem kötelező
szövegfájlba írhatod (`EPVI.RC`, lásd a 4. fejezetet).

### Az EPSUITE telepítővel (ajánlott)

Az EPSUITE csomag telepítője az Enterprise 128-on fut. Megmutatja, melyik
program van már a kártyán és melyik az új, és a kiválasztottakat a
választott partíció `\BIN` mappájába másolja, például `Q:\BIN\EPVI.COM`.
Frissítésnél a meglévő beállításfájlokat nem írja felül. Utána az EPBASH-ból
bármelyik meghajtóról és mappából indíthatod:

    epvi
    epvi level.txt

Hogy melyik verzió van a gépen, azt az `epvi -v` vagy `epvi --version`
mutatja meg (EPBASH 1.32-től): a shell kiírja a verziószámot, például
`1.23`, és a promptnál maradsz, az EPVI el sem indul.

Az `EPVI.RC`-t az EPVI először az aktuális mappában keresi, aztán az
`EPVI.COM` mellett, így a program minden fájlja maradhat a `\BIN`-ben.

### Kézzel, SD kártyára vagy lemezre

1. Másold az `EPVI.COM` fájlt a kártya vagy a lemez `\BIN` mappájába (ott
   keresi az EPBASH), vagy bármelyik mappába, ahonnan BASIC-ből töltöd.
2. Ha van EPBASH: `epvi`. Ha nincs: BASIC-ből `LOAD "EPVI.COM"`.

A régi `EPVI.COM` helyére egyszerűen rámásolhatod az újat, a beállítások
(`EPVI.RC`) megmaradnak.

### Emulátorban

Az ep128emu-ban egy saját mappába másold, és `LOAD "FILE:EPVI.COM"`
paranccsal indítsd. A részletek a 4. fejezetben vannak („Emulátorban”).

### Mennyi memória kell?

128 KB-on is fut. 256 KB-tól minden funkció működik (diff, fájlfa,
szintaxiskiemelés, nagy fájlok és a többi), és minél több a memória, annál
több fájl lehet nyitva egyszerre. A részletek a 4. fejezet „Memória”
részében vannak.
