From LeanImport Require Import Lean.

(* A library of row X-lazy-kept-out of the Rocq ids (README.md, "Rocq ids", item 9), which never loads
   ids_order_saved_m1l: ids_order_saved_m2 under Lean Lazy Instantiation: it saves RLIN.Wm
   (dumps/lean434/ids_wm_b.ndjson up to the line before RLIN.Wm.f's, 65) undeclared, field f keyed by index and field
   g by name. *)
Set Lean Error Mode "Skip".
Set Lean Lazy Instantiation.
Redirect "ids_order_saved_m2l.log" Lean Import "../dumps/lean434/ids_wm_b.ndjson" 1 65.
Unset Lean Lazy Instantiation.
Redirect "ids_order_saved_m2l_map.log" Lean Print Ids.
