From LeanImport Require Import Lean.
From Test Require ids_order_saved_a.

(* Row X-require-ab of the Rocq ids (README.md, "Rocq ids", item 9): one library's entry RLIN.W.v, not in projection
   form, and another's projection of RLIN.W keyed by name, brought together by Require: the load records and warns
   the key conflict, and Lean Print Ids reports the one id of two constants under it. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_ab_require.log" From Test Require ids_order_saved_b.
Redirect "ids_order_reload_ab.log" Lean Import "../dumps/lean434/ids_wv.ndjson".
Redirect "ids_order_reload_ab_map.log" Lean Print Ids.
