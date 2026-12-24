# Programírás: EPVI, shell és EPZ80 együtt

Három program dolgozik egymás kezére. Az **EPVI** szerkesztőben írod meg az assembly programot, az **EPBASH** shell lefordítja és elindítja, az **EPZ80** pedig lépésenként megmutatja, mi történik benne. Egyikből a másikba egyetlen paranccsal jutsz át, és mindig ugyanahhoz a sorhoz kerülsz vissza.

| Mit szeretnél? | EPVI-ben | A shellben |
|---|---|---|
| megírni a programot | | `epvi proba.asm` |
| lefordítani és elindítani | `:run` | `asm -r proba.asm` |
| lépésenként végignézni, hibát keresni | `:debug` | `epz80 proba.asm` |
| vissza a kódhoz | | az EPZ80-ban az **E** gomb |

Mindhárom programnak ugyanazon a lemezen vagy partíción kell lennie. A `BASH.COM` a gyökérben, az `EPVI.COM`, `EPZ80.COM` és `EPZ80.DAT` a `BIN` könyvtárban van. A shellt indítsd el először, abból nyisd meg az EPVI-t: a `:run` és a `:debug` a shellen keresztül működik.

## Egy példa végig

A példaprogram csillagokat rajzol, minden sorba eggyel többet. A shellben írd be:

```
epvi proba.asm
```

Az EPVI-ben az `i` gombbal kezdhetsz írni, az ESC fejezi be. A program:

```
; PROBA.ASM: csillagok, mindig eggyel tobb
        ORG  100h
start:  LD   L,1          ; ennyi csillag az elso sorban
sor:    LD   H,L
csillag:
        LD   B,"*"
        CALL kiir
        DEC  H
        JR   NZ,csillag
        LD   B,13         ; uj sor
        CALL kiir
        LD   B,10
        CALL kiir
        INC  L
        LD   A,L
        CP   6            ; ot sor utan vege
        JR   NZ,sor
        RET
; B kiirasa a kepernyore (az 1-es csatornara)
kiir:   LD   A,1
        EXOS 7
        RET
```

A megjegyzésekbe ékezet nélkül írj, mert az EPVI az ékezetes betűket nem ismeri.

## Futtatás: `:run`

A `:run` elmenti a programot, lefordítja és elindítja. A végén a `(key)` felirat egy gombnyomásra vár, utána visszakerülsz az EPVI-be, ugyanahhoz a sorhoz. Ha a fordító hibát talál, a hibás sornál állsz meg.

![A program az EPVI-ben](kepek/kor1_epvi.png) ![:run után](kepek/kor2_run.png)

A program elején nem kell képernyőt nyitni: ha a forrás nem nyit csatornát, a gép készen adja az **1-es csatornán a képernyőt**, a **2-esen a billentyűzetet** és egy vermet. A program végét egy `RET` jelenti. Az EPZ80 ugyanígy működik, ezért ugyanaz a program mindkét helyen változtatás nélkül fut.

## Léptetés: `:debug`

A `:debug` ugyanezt a programot az EPZ80 debuggerében nyitja meg, a kurzor annál a sornál áll, ahol az EPVI-ben voltál. A sárga sor a következő utasítás, jobbra a regiszterek, középen magyarul az, hogy mi történik, alul a memória vagy a program képernyője.

![A debuggerben](kepek/kor3_debug.png) ![Az E gomb után újra az EPVI-ben](kepek/kor4_vissza.png)

| Gomb | |
|---|---|
| **F5** | egy utasítás végrehajtása |
| **F4** | egy lépés vissza |
| **F6** | egy lépés, de a CALL és az LDIR egyben |
| **F7** | futás a töréspontig vagy a végéig, ESC megállítja |
| **B** | töréspont a kurzor sorában |
| **TAB** | memória vagy a program képernyője |
| **E** | vissza az EPVI-be, az éppen végrehajtott sorhoz |
| **F1** | súgó |

Ha a debuggerből **E** helyett ESC-pel lépsz ki, akkor is oda kerülsz vissza, ahonnan jöttél.

> A teljes leírás az EPZ80 kézikönyvében van: 29 lecke az alapoktól a Nick és Dave chipig, a debugger minden gombja és a saját `.COM` fájl készítése.
