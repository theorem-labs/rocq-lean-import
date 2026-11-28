From LeanImport Require Import Lean.
From Test Require ids_order_saved_h.

(* Row X-require-conflict of the Rocq ids, the mirror order of tests/ids_order_reload_gh.v: the keys of
   ids_order_saved_g hold, its projection RLIN_Wk_v and ids_order_saved_h's definition RLIN_Wk_v are reported under
   the recorded conflict, and RLIN.Wk at a new instance is refused. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_hg_require.log" From Test Require ids_order_saved_g.
Redirect "ids_order_reload_hg.log" Lean Import "../dumps/lean434/ids_wk_b.ndjson".
Redirect "ids_order_reload_hg_map.log" Lean Print Ids.
