From LeanImport Require Import Lean.

(* Row X-lazy-failed-up of the Rocq ids (README.md, "Rocq ids", item 9), the twin of tests/ids_order_reload_wfu.v
   without lazy mode: ids_order_saved_wfun refused RLIN.useWmfu and saved no entry of it, so the export that uses it
   (dumps/lean434/ids_wm_fu.ndjson, line 66, RLIN.useWmfu0) is refused, RLIN.useWmfu missing. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wfun_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_wfun_require_w.log" From Test Require ids_order_saved_wf.
Redirect "ids_order_reload_wfun_require_u.log" From Test Require ids_order_saved_wfun.
Redirect "ids_order_reload_wfun.log" Lean Import "../dumps/lean434/ids_wm_fu.ndjson" 64.
Redirect "ids_order_reload_wfun_map.log" Lean Print Ids.
