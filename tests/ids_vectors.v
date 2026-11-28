From LeanImport Require Import Lean.

(* README.md, "Rocq ids", item 10: the importer's ids against the vector file tests/ids_vectors.tsv (row C2 of the
   naming table; tests/Makefile extracts it from tests/ids_vectors.tsv.zip), and the command's failure on a line it
   cannot read and on a missing file (row C4), and on a line whose id decodes to no object (row C6):
   ids_vectors_hex.tsv's id holds a role [u] of 18 hexadecimal digits, more than a code point has, and
   ids_vectors_overflow.tsv's a segment length of max_int (the command stops at its first bad line, so each id has a
   file of its own). tests/ids_vectors.expect checks the logs. *)
Redirect "ids_vectors.log" Lean Check Ids Vectors "ids_vectors.tsv".
Redirect "ids_vectors_bad.log" Fail Lean Check Ids Vectors "ids_vectors_bad.tsv".
Redirect "ids_vectors_missing.log" Fail Lean Check Ids Vectors "ids_vectors_missing.tsv".
Redirect "ids_vectors_hex.log" Fail Lean Check Ids Vectors "ids_vectors_hex.tsv".
Redirect "ids_vectors_overflow.log" Fail Lean Check Ids Vectors "ids_vectors_overflow.tsv".
