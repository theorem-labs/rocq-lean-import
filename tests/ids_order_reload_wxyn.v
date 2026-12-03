From LeanImport Require Import Lean.

(* Row X-lazy-two-saves of the Rocq ids (README.md, "Rocq ids", item 9), X then Y, without lazy mode, the twin of
   tests/ids_order_reload_wxy.v: ids_order_saved_wdn declared RLIN.Wm.g at instance 0, and ids_order_saved_wln refused
   its own when it saved it, so the export that uses RLIN.Wm.g (dumps/lean434/ids_wm_gp.ndjson, line 69, RLIN.useWmgp)
   is accepted with ids_order_saved_wdn's constant. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wxyn_require_0.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_wxyn_require_1.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_reload_wxyn_require_2.log" From Test Require ids_order_saved_wdn.
Redirect "ids_order_reload_wxyn_require_3.log" From Test Require ids_order_saved_wln.
Redirect "ids_order_reload_wxyn.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 67.
Redirect "ids_order_reload_wxyn_map.log" Lean Print Ids.
