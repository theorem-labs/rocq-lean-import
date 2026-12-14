From LeanImport Require Import Lean.

(* Row X-lazy-failed-up of the Rocq ids (README.md, "Rocq ids", item 9): ids_order_saved_wfu saved RLIN.useWmfu under
   Lean Lazy Instantiation, where without lazy mode, under Lean Upfront Instantiation, its declaration fails at
   instance 1. This module, which loads it after ids_order_saved_m1 and ids_order_saved_wf, declares it at instance 0
   for the export that uses it there (dumps/lean434/ids_wm_fu.ndjson, line 66, RLIN.useWmfu0), RLIN.Wm.f too, from its
   exempt entry; in tests/ids_order_reload_wfun.v, its twin without lazy mode, the library saved no entry
   RLIN.useWmfu, and the line is refused. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_wfu_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_reload_wfu_require_w.log" From Test Require ids_order_saved_wf.
Redirect "ids_order_reload_wfu_require_u.log" From Test Require ids_order_saved_wfu.
Redirect "ids_order_reload_wfu.log" Lean Import "../dumps/lean434/ids_wm_fu.ndjson" 64.
Redirect "ids_order_reload_wfu_map.log" Lean Print Ids.
