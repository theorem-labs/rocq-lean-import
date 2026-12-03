From LeanImport Require Import Lean.

(* Row X-lazy-two-saves of the Rocq ids (README.md, "Rocq ids", item 9), Y then X, without lazy mode, the twin of
   tests/ids_order_reload_wyx.v: ids_order_saved_wln refused its entry RLIN.Wm.g when it saved it, and
   ids_order_saved_wdn declared RLIN.Wm.g at instance 0, so the export that uses it (dumps/lean434/ids_wm_gp.ndjson,
   line 69, RLIN.useWmgp) is accepted with that constant. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wyxn_require_0.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_wyxn_require_1.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_reload_wyxn_require_2.log" From Test Require ids_order_saved_wln.
Redirect "ids_order_reload_wyxn_require_3.log" From Test Require ids_order_saved_wdn.
Redirect "ids_order_reload_wyxn.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 67.
Redirect "ids_order_reload_wyxn_map.log" Lean Print Ids.
