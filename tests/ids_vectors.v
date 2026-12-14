From LeanImport Require Import Lean.

(* README.md, "Rocq ids", item 10: the importer's ids and bindings against the vector file tests/ids_vectors.tsv
   (row C2 of the naming table; tests/Makefile extracts it from tests/ids_vectors.tsv.zip), in a module that loads
   LeanImport.Lean alone, and the command's failure on a line whose id is not the importer's (ids_vectors_bad.tsv:
   Foo.le.refl, a name the import does not bind) and on a missing file (row C4), and on a line whose id decodes to no
   object (row C6): ids_vectors_hex.tsv's id holds a role [u] of 18 hexadecimal digits, more than a code point has,
   and ids_vectors_overflow.tsv's a segment length of max_int (the command stops at its first bad line, so each id
   has a file of its own). Its failure on a binding line whose constant is not the
   importer's (ids_vectors_rebound.tsv: Nat.succ, constructor 1 of Nat, given as constructor 0), on an id line of a
   name the import binds (ids_vectors_unbound.tsv: Nat), on an id line of a constructor the import binds
   (ids_vectors_ctor.tsv: Nat.succ), on a binding line of that constructor with no position (ids_vectors_ctorpos.tsv:
   bound:-, which tests/ids_bound.v shows Lean Check Bindings refuses too), and on a binding line of a name the import
   declares (ids_vectors_declared.tsv: Nat.add). tests/ids_vectors.expect checks the logs. *)
Redirect "ids_vectors.log" Lean Check Ids Vectors "ids_vectors.tsv".
Redirect "ids_vectors_bad.log" Fail Lean Check Ids Vectors "ids_vectors_bad.tsv".
Redirect "ids_vectors_missing.log" Fail Lean Check Ids Vectors "ids_vectors_missing.tsv".
Redirect "ids_vectors_hex.log" Fail Lean Check Ids Vectors "ids_vectors_hex.tsv".
Redirect "ids_vectors_overflow.log" Fail Lean Check Ids Vectors "ids_vectors_overflow.tsv".
Redirect "ids_vectors_rebound.log" Fail Lean Check Ids Vectors "ids_vectors_rebound.tsv".
Redirect "ids_vectors_unbound.log" Fail Lean Check Ids Vectors "ids_vectors_unbound.tsv".
Redirect "ids_vectors_ctor.log" Fail Lean Check Ids Vectors "ids_vectors_ctor.tsv".
Redirect "ids_vectors_ctorpos.log" Fail Lean Check Ids Vectors "ids_vectors_ctorpos.tsv".
Redirect "ids_vectors_declared.log" Fail Lean Check Ids Vectors "ids_vectors_declared.tsv".
