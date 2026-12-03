From LeanImport Require Import Lean.
From Test Require ids_order_saved_h2.

(* Row X-require-conflict-p of the Rocq ids (README.md, "Rocq ids", item 9): under the key conflict of RLIN.Wk, an
   RLIN.Wk.v in projection form (dumps/lean434/ids_wk_p.ndjson) is refused before it could be bound to the projection
   of the library whose keys hold. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_hg2_require.log" From Test Require ids_order_saved_g.
Redirect "ids_order_reload_hg2.log" Lean Import "../dumps/lean434/ids_wk_p.ndjson".
Redirect "ids_order_reload_hg2_map.log" Lean Print Ids.
