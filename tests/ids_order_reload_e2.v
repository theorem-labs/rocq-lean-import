From LeanImport Require Import Lean.
From Test Require ids_order_saved_a.

(* Row X-view-1 of the Rocq ids, the other order: ids_order_saved_e after ids_order_saved_a loads
   ids_order_saved_b as its dependency, and ids_order_saved_e's leaves agree with it: RLIN.useP2 imports. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_e2_require.log" From Test Require ids_order_saved_e.
Redirect "ids_order_reload_e2.log" Lean Import "../dumps/lean434/ids_use_p2.ndjson".
Redirect "ids_order_reload_e2_map.log" Lean Print Ids.
Check RLIN_useP2.
