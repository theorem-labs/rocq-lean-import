From LeanImport Require Import Lean ULiftCumulativeRegistration.

(* README.md, "Rocq ids", item 10: the bindings that tests/ids_vectors.tsv has no line for, in a module that also
   loads ULiftCumulativeRegistration: the Quot family at each of its instances, and ULift, ULift.up, ULift.down at
   instance 0 and the two schemes of ULift.rec (j = 0 and 1), bound to the cumulative definitions; ULift.down at
   instance 1 and ULift.rec at j = 2, which no registration names, keep their ids. tests/ids_vectors_bound.expect
   checks the log. *)
Redirect "ids_vectors_bound.log" Lean Check Ids Vectors "ids_vectors_bound.tsv".
