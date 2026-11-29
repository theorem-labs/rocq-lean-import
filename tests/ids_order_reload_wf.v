From LeanImport Require Import Lean.

(* Row X-lazy-inst-f of the Rocq ids (README.md, "Rocq ids", item 9), the second exception lazy mode makes, for an
   S.f: this module loads ids_order_saved_m1 (RLIN.Wm, both fields keyed by name), then ids_order_saved_wf, whose
   entry RLIN.Wm.f, not in projection form, meets those keys (the key conflict of RLIN.Wm). The export that then asks
   for RLIN.Wm.f at instance 1 (dumps/lean434/ids_wm_fu.ndjson, line 60, RLIN.useWmf1b) is refused: lazy mode declares
   in the module that uses it only the instances asked there, and instance 1 is no exempt instance. Without lazy mode
   the library declared it (tests/ids_order_reload_wfn.v). *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wf_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_wf_require_w.log" From Test Require ids_order_saved_wf.
Redirect "ids_order_reload_wf.log" Lean Import "../dumps/lean434/ids_wm_fu.ndjson" 59 61.
Redirect "ids_order_reload_wf_map.log" Lean Print Ids.
