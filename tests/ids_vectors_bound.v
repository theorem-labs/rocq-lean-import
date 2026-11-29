From LeanImport Require Import Lean ULiftCumulativeRegistration.

(* README.md, "Rocq ids", item 10: the bindings that tests/ids_vectors.tsv has no line for, in a module that also
   loads ULiftCumulativeRegistration: the Quot family at each of its instances, and ULift and ULift.up at instance 0
   and the two schemes of ULift.rec (j = 0 and 1), bound to the cumulative definitions. ULift.down keeps its id at
   instance 0 (an export that defines it, as every Lean 4 export does, declares it under that id) and at instance 1,
   and so does ULift.rec at j = 2, which no registration names. tests/ids_vectors_bound.expect checks the log. *)
Redirect "ids_vectors_bound.log" Lean Check Ids Vectors "ids_vectors_bound.tsv".
