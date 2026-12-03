From LeanImport Require Import Lean.

(* Row X-lazy-later of the Rocq ids (README.md, "Rocq ids", item 9), without lazy mode, the twin of
   tests/ids_order_reload_wp.v: ids_order_saved_wpn declared RLIN.Wm.g at instance 0, bound to the projection of
   ids_order_saved_m1, before it loaded ids_order_saved_mf; after ids_order_saved_mf2, the export that uses RLIN.Wm.g
   at instance 0 (dumps/lean434/ids_wm_gp.ndjson, line 69, RLIN.useWmgp) is accepted with that constant. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wpn_require_p.log" From Test Require ids_order_saved_wpn.
Redirect "ids_order_reload_wpn_require_f2.log" From Test Require ids_order_saved_mf2.
Redirect "ids_order_reload_wpn.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 67.
Redirect "ids_order_reload_wpn_map.log" Lean Print Ids.
