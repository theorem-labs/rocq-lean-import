From LeanImport Require Import Lean.

(* A library of row X-lazy-inst-up of the Rocq ids (README.md, "Rocq ids", item 9): under Lean Lazy Instantiation,
   which declares nothing, it saves dumps/lean434/ids_wk_u.ndjson but its last line (RLIN.useWk) undeclared: Nat and
   RLIN.Wk (its field keyed by name, lines 1-83) under Lean Upfront Instantiation too, then the rest (True among
   them); ids_order_saved_wupn is its twin. *)
Set Lean Error Mode "Skip".
Set Lean Lazy Instantiation.
Set Lean Upfront Instantiation.
Redirect "ids_order_saved_wup_a.log" Lean Import "../dumps/lean434/ids_wk_u.ndjson" 1 84.
Unset Lean Upfront Instantiation.
Redirect "ids_order_saved_wup.log" Lean Import "../dumps/lean434/ids_wk_u.ndjson" 84 183.
Unset Lean Lazy Instantiation.
Redirect "ids_order_saved_wup_map.log" Lean Print Ids.
