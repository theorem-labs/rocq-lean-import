From LeanImport Require Import Lean.
From Test Require ids_order_saved_l1.

(* Row X-lazy-reload of the Rocq ids (README.md, "Rocq ids", item 9), its first order: two libraries that never
   loaded each other saved RLIN.Wk undeclared under Lean Lazy Instantiation, ids_order_saved_l1 its field keyed by
   name and ids_order_saved_l2 by index. As without lazy mode, the second Require warns, and the export that then
   asks for RLIN.Wk at instance 1 (ids_wk_u.ndjson, RLIN.useWk) is refused. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_l12_require.log" From Test Require ids_order_saved_l2.
Redirect "ids_order_reload_l12.log" Lean Import "../dumps/lean434/ids_wk_u.ndjson".
Redirect "ids_order_reload_l12_map.log" Lean Print Ids.
