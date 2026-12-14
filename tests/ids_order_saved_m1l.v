From LeanImport Require Import Lean.

(* A library of row X-lazy-kept-out of the Rocq ids (README.md, "Rocq ids", item 9), ids_order_saved_m1 under Lean
   Lazy Instantiation: it saves RLIN.Wm (dumps/lean434/ids_wm_a.ndjson) undeclared, both fields keyed by name. *)
Set Lean Error Mode "Skip".
Set Lean Lazy Instantiation.
Redirect "ids_order_saved_m1l.log" Lean Import "../dumps/lean434/ids_wm_a.ndjson".
Unset Lean Lazy Instantiation.
Redirect "ids_order_saved_m1l_map.log" Lean Print Ids.
