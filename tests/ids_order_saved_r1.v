From LeanImport Require Import Lean.
From Test Require ids_order_saved_g.

(* Row X-lazy-declared of the Rocq ids (README.md, "Rocq ids", item 9), its module: a library declared RLIN.Wk
   without lazy mode, its field keyed by name (ids_order_saved_g); this module, under Lean Lazy Instantiation, imports
   ids_wk_b.ndjson up to RLIN.Wk.v (line 159), not in projection form, then asks for RLIN.Wk at the new instance 1
   (ids_wk_u.ndjson, RLIN.useWk). RLIN.Wk.v is refused when it is saved, as without lazy mode, so the module saves
   nothing that tests/ids_order_reload_r1.v, which loads it, could record. *)
Set Lean Error Mode "Skip".
Set Lean Lazy Instantiation.
Redirect "ids_order_saved_r1_b.log" Lean Import "../dumps/lean434/ids_wk_b.ndjson" 1 160.
Unset Lean Lazy Instantiation.
Redirect "ids_order_saved_r1.log" Lean Import "../dumps/lean434/ids_wk_u.ndjson".
Redirect "ids_order_saved_r1_map.log" Lean Print Ids.
