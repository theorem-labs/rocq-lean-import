From LeanImport Require Import Lean.

(* Row J-value of the Rocq ids (README.md, "Rocq ids", items 5 and 6): dumps/lean434/ids_planted_value.ndjson plants
   RLINQ.x := fun self => 0, not the projection function: RLINQ's field is keyed by index, and RLINQ.x is a
   definition of its own. A file of its own: the names of ids.ndjson are imported once per file. *)
Set Lean Error Mode "Skip".
Redirect "ids_red_value.log" Lean Import "../dumps/lean434/ids_planted_value.ndjson".
Redirect "ids_red_value_map.log" Lean Print Ids.
Check RLINQ_x.
Check RLINQ__m0.
