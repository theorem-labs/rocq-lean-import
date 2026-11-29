From LeanImport Require Import Lean.

(* Row X-lazy-failed of the Rocq ids (README.md, "Rocq ids", item 9), without lazy mode, the twin of
   tests/ids_order_reload_wu.v: ids_order_saved_wun refused RLIN.Wm.g and RLIN.useWmgp, so the export line of
   RLIN.useWmgp (dumps/lean434/ids_wm_gp.ndjson, line 69) is refused here, RLIN.Wm.g missing. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wun_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_wun_require_f.log" From Test Require ids_order_saved_mf.
Redirect "ids_order_reload_wun_require_u.log" From Test Require ids_order_saved_wun.
Redirect "ids_order_reload_wun.log" Lean Import "../dumps/lean434/ids_wm_gp.ndjson" 67.
