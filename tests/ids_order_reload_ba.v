From LeanImport Require Import Lean.
From Test Require ids_order_saved_b.

(* Row X-require-ba of the Rocq ids, the mirror order of tests/ids_order_reload_ab.v: the incoming entry RLIN.W.v
   meets the merged keys of RLIN.W; the same key conflict, warned. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_ba_require.log" From Test Require ids_order_saved_a.
Redirect "ids_order_reload_ba.log" Lean Import "../dumps/lean434/ids_wv.ndjson".
Redirect "ids_order_reload_ba_map.log" Lean Print Ids.
