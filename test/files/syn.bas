100 PROGRAM "Szamok"
110 REM negyzetek es kobok
120 FOR I=1 TO 5
130   PRINT I,I*I,I*I*I ! harom oszlop
140 NEXT
150 LET A$="FOR TO NEXT":PRINT A$
160 IF A$<>"" THEN PRINT CHR$(65)
170 END
