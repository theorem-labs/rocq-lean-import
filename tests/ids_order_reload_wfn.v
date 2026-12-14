From LeanImport Require Import Lean.

(* Row X-lazy-inst-f of the Rocq ids (README.md, "Rocq ids", item 9), the twin of tests/ids_order_reload_wf.v without
   lazy mode: ids_order_saved_wfn declared RLIN.Wm.f at instance 1 before any conflict, so after the key conflict of
   RLIN.Wm, which its entry meets here, the export that asks for that instance (dumps/lean434/ids_wm_fu.ndjson, line
   60, RLIN.useWmf1b) is accepted with that constant. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wfn_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_wfn_require_w.log" From Test Require ids_order_saved_wfn.
Redirect "ids_order_reload_wfn.log" Lean Import "../dumps/lean434/ids_wm_fu.ndjson" 59 61.
Redirect "ids_order_reload_wfn_map.log" Lean Print Ids.
