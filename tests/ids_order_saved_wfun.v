From LeanImport Require Import Lean.

(* A library of row X-lazy-failed-up of the Rocq ids (README.md, "Rocq ids", item 9), the twin of ids_order_saved_wfu
   without lazy mode: under Lean Upfront Instantiation RLIN.useWmfu (dumps/lean434/ids_wm_fu.ndjson, line 63) is
   declared at instance 0, from the exempt instance 0 of RLIN.Wm.f, but its instance 1 asks for RLIN.Wm.f at instance
   1, which the key conflict refuses, so the entry is refused and nothing of it stays. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_wfun_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_saved_wfun_require_w.log" From Test Require ids_order_saved_wf.
Set Lean Upfront Instantiation.
Redirect "ids_order_saved_wfun.log" Lean Import "../dumps/lean434/ids_wm_fu.ndjson" 61 64.
Unset Lean Upfront Instantiation.
Redirect "ids_order_saved_wfun_map.log" Lean Print Ids.
