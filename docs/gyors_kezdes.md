## 2. Gyors kezdés

Ez a fejezet nyolc lépésben végigvezet az EPVI legfontosabb funkcióin: egy
rövid bevásárlólistát írunk, javítunk, keresünk és cserélünk benne,
elmentjük, majd egy második fájlt nyitunk mellé. Minden lépésnél ott van,
mit nyomj le, és képen, mit látsz utána. A billentyűket pontosan úgy írd be,
ahogy itt szerepelnek (a kis- és nagybetű számít). A részleteket a
következő fejezetek írják le.

### 1. lépés: indítás

Másold az `EPVI.COM` fájlt a lemezre vagy az SD kártyára, és BASIC-ből
indítsd el:

    LOAD "EPVI.COM"

Emulátorban: `LOAD "FILE:EPVI.COM"`. Üres szöveget látsz, alul a
státuszsorban a verziót. Az EPVI **normál módban** indul: itt a billentyűk
parancsok, és nem írnak a szövegbe.

![1. lépés: indulás után](kepek/qs1.png)

### 2. lépés: új fájl és gépelés

Írd be: `:e LISTA.TXT` és ENTER (emulátorban `:e FILE:LISTA.TXT`). Ezzel
megnyitod a fájlt; ha még nincs ilyen, újat kezdesz. Nyomd le az `i`
billentyűt: beszúró módba kerülsz, a státuszsorban `-- INSERT --` látszik.
Most gépelj, ahogy bármely szövegszerkesztőben, ENTER-rel új sort kezdve:

    Bevasarlas

    alma 2 kg
    kenyer 1
    tej 2 liter
    alma 1 kg, piros
    sajt 20 dkg

![2. lépés: gépelés beszúró módban](kepek/qs2.png)

Ha kész, nyomj **ESC**-et: visszakerülsz normál módba. Ha valaha nem tudod,
melyik módban vagy, nyomj ESC-et.

### 3. lépés: mozgás és javítás

Normál módban a nyilakkal vagy a `h` `j` `k` `l` billentyűkkel mozogsz
(balra, le, fel, jobbra), a `w` a következő szóra ugrik, a `gg` a fájl
elejére. Az alma mennyiségét javítsuk 3 kg-ra:

1. `gg` a fájl elejére, `jj` két sorral lejjebb, `w` a `2`-re.
2. `cw` törli a szót, és beszúró módba lép: írd be `3`, majd ESC.

Egy karaktert az `x` töröl, az `u` visszavonja az utolsó változtatást, a
`Ctrl-R` újra elvégzi.

![3. lépés: a 2 helyén 3](kepek/qs3.png)

### 4. lépés: sor törlése és beillesztése

A `j` a kenyér sorára visz. A `dd` kivágja a sort, a `p` a következő sor
után beilleszti: a kenyér és a tej helyet cserél. A `yy` kivágás helyett
másol, és a `p` ugyanígy illeszti be.

![4. lépés: két sor helyet cserélt](kepek/qs4.png)

### 5. lépés: keresés

A `gg` után írd be: `/alma` és ENTER. A kurzor az első találatra ugrik, és
minden találat ki van emelve; az `n` a következőre visz, az `N` az
előzőre. Visszafelé a `?alma` keres.

![5. lépés: keresés, a találatok kiemelve](kepek/qs5.png)

### 6. lépés: csere

Írd be: `:%s/alma/korte/g` és ENTER. A `%` az egész fájlt jelenti, a `g`
a sor összes találatát. A státuszsor megírja, hány csere történt; az `u`
egyben visszavonja.

![6. lépés: csere az egész fájlban](kepek/qs6.png)

### 7. lépés: mentés

Írd be: `:w` és ENTER. A státuszsor mutatja a fájl nevét, sorainak és
bájtjainak számát. Más néven a `:w UJ.TXT` ment.

![7. lépés: mentés](kepek/qs7.png)

### 8. lépés: két fájl egymás mellett, kilépés

Írd be: `:vsp HELLO.C` és ENTER (emulátorban `:vsp FILE:HELLO.C`). A
képernyő kettéoszlik, bal oldalon az új fájl, jobb oldalon a lista. A
`Ctrl-W` kétszer lenyomva vált a két ablak között, a `:q` bezárja az egyiket.
A program, BASIC és C forrás színesen jelenik meg (256 KB-tól).

![8. lépés: két fájl egymás mellett](kepek/qs8.png)

Kilépés: `:q` (ha minden mentve van), `:wq` (mentés és kilépés) vagy `:q!`
(kilépés mentés nélkül). Kilépés után a BASIC-ben vagy.

**Hogyan tovább?** A `:help` két oldalon összefoglalja a billentyűket. A 3.
fejezet a módokat és az alapokat, a 7. fejezet minden funkciót leír, az
`epvi_gyorstalpalo.pdf` pedig egy lapon foglalja össze a leggyakoribbakat.
