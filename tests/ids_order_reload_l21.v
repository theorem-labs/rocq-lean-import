From LeanImport Require Import Lean.
From Test Require ids_order_saved_l2.

(* Row X-lazy-reload of the Rocq ids (README.md, "Rocq ids", item 9), its second order: as
   tests/ids_order_reload_l12.v with the two Requires swapped. The second Require warns, the keys of
   ids_order_saved_l1 hold, and RLIN.Wk at instance 1 is refused. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_l21_require.log" From Test Require ids_order_saved_l1.
Redirect "ids_order_reload_l21.log" Lean Import "../dumps/lean434/ids_wk_u.ndjson".
Redirect "ids_order_reload_l21_map.log" Lean Print Ids.
