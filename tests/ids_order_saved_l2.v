From LeanImport Require Import Lean.

(* A library of row X-lazy-reload of the Rocq ids (README.md, "Rocq ids", item 9): under Lean Lazy Instantiation it
   imports dumps/lean434/ids_wk_b.ndjson up to the line before RLIN.Wk.v's (159) and saves RLIN.Wk undeclared, its
   field keyed by index (the pass of the whole export finds RLIN.Wk.v, not in projection form). *)
Set Lean Error Mode "Skip".
Set Lean Lazy Instantiation.
Redirect "ids_order_saved_l2.log" Lean Import "../dumps/lean434/ids_wk_b.ndjson" 1 159.
Unset Lean Lazy Instantiation.
Redirect "ids_order_saved_l2_map.log" Lean Print Ids.
