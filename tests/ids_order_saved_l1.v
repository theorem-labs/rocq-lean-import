From LeanImport Require Import Lean.

(* A library of rows X-lazy-require and X-lazy-reload of the Rocq ids (README.md, "Rocq ids", item 9): under Lean
   Lazy Instantiation it imports dumps/lean434/ids_wk_a.ndjson and saves RLIN.Wk undeclared, its field keyed by name
   (ids_wk_a.ndjson holds no RLIN.Wk.v). *)
Set Lean Error Mode "Skip".
Set Lean Lazy Instantiation.
Redirect "ids_order_saved_l1.log" Lean Import "../dumps/lean434/ids_wk_a.ndjson".
Unset Lean Lazy Instantiation.
Redirect "ids_order_saved_l1_map.log" Lean Print Ids.
