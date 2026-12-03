From LeanImport Require Import Lean ULiftCumulativeRegistration.

(* README.md, "Rocq ids", item 10: the names the import binds instead of declaring them. In this module, which loads
   LeanImport.Lean and ULiftCumulativeRegistration, Lean Print Bindings prints the importer's list, read from its own
   tables and registrations, and Lean Check Bindings fails unless tests/ids_bound.tsv is exactly that list and the
   bound lines of tests/ids_vectors.tsv and tests/ids_vectors_bound.tsv together are exactly its lines of path both,
   each once. The command fails on a vector file whose bound line gives Nat.succ the constructor position 0
   (ids_vectors_rebound.tsv), or no position (ids_vectors_ctorpos.tsv: bound:-, which Lean Check Ids Vectors refuses
   too, tests/ids_vectors.v), and on one with no bound line (ids_vectors_bad.tsv). tests/ids_bound.expect checks the
   logs. *)
Redirect "ids_bound_print.log" Lean Print Bindings.
Redirect "ids_bound.log" Lean Check Bindings "ids_bound.tsv" "ids_vectors.tsv" "ids_vectors_bound.tsv".
Redirect "ids_bound_rebound.log" Fail Lean Check Bindings "ids_bound.tsv" "ids_vectors_rebound.tsv".
Redirect "ids_bound_ctorpos.log" Fail Lean Check Bindings "ids_bound.tsv" "ids_vectors_ctorpos.tsv".
Redirect "ids_bound_bad.log" Fail Lean Check Bindings "ids_bound.tsv" "ids_vectors_bad.tsv".
