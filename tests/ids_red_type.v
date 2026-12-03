From LeanImport Require Import Lean.

(* Row J-type of the Rocq ids (README.md, "Rocq ids", item 5): dumps/lean434/ids_planted_type.ndjson gives RLINQ.x
   the projection's value and the type RLINQ -> RLINQ: it is the projection, whose type does not convert, and is
   refused. *)
Set Lean Error Mode "Skip".
Redirect "ids_red_type.log" Lean Import "../dumps/lean434/ids_planted_type.ndjson".
Redirect "ids_red_type_map.log" Lean Print Ids.
Check RLINQ_x.
