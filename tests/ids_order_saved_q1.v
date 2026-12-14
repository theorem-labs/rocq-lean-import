From LeanImport Require Import Lean.

(* A library of row X-lazy-require-0 of the Rocq ids (README.md, "Rocq ids", item 9), without lazy mode: it
   declares RLIN.Wk at instance 0 when it saves it (ids_wk_a.ndjson), its field keyed by name, then loads
   ids_order_saved_wkv, whose entry RLIN.Wk.v is not in projection form, and records the conflict.
   tests/ids_order_reload_q1.v loads it. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_q1_a.log" Lean Import "../dumps/lean434/ids_wk_a.ndjson".
Redirect "ids_order_saved_q1_require.log" From Test Require ids_order_saved_wkv.
Redirect "ids_order_saved_q1_map.log" Lean Print Ids.
