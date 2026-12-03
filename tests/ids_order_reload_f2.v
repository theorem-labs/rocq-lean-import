From LeanImport Require Import Lean.

(* Row X-view-2 of the Rocq ids, the other order: loading ids_order_saved_f2 meets nothing. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_f2_require.log" From Test Require ids_order_saved_f2.
Redirect "ids_order_reload_f2.log" Lean Import "../dumps/lean434/ids_use_p2.ndjson".
Redirect "ids_order_reload_f2_map.log" Lean Print Ids.
Check RLIN_useP2.
