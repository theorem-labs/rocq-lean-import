From LeanImport Require Import Lean.

(* Row X-lazy-later-d of the Rocq ids (README.md, "Rocq ids", item 9), without lazy mode, the twin of
   tests/ids_order_reload_wd.v: ids_order_saved_wdn declared RLIN.Wm.g at instance 0, so the export that uses it
   (dumps/lean434/ids_wm_gp.ndjson, line 69, RLIN.useWmgp) is accepted with that constant. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wdn_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_wdn_require_f.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_reload_wdn_require_d.log" From Test Require ids_order_saved_wdn.
Redirect "ids_order_reload_wdn.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 67.
Redirect "ids_order_reload_wdn_map.log" Lean Print Ids.
