From LeanImport Require Import Lean.

(* A library of row X-lazy-failed-up of the Rocq ids (README.md, "Rocq ids", item 9): it loads ids_order_saved_m1 and
   ids_order_saved_wf (the key conflict of RLIN.Wm, whose entry RLIN.Wm.f is not marked), then, under Lean Upfront
   Instantiation and Lean Lazy Instantiation, saves undeclared RLIN.useWmfu.{u} : Nat := RLIN.Wm.f.{u}
   (dumps/lean434/ids_wm_fu.ndjson, line 63); ids_order_saved_wfun is its twin. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_wfu_require_a.log" From Test Require ids_order_saved_m1.
Redirect "ids_order_saved_wfu_require_w.log" From Test Require ids_order_saved_wf.
Set Lean Upfront Instantiation.
Set Lean Lazy Instantiation.
Redirect "ids_order_saved_wfu.log" Lean Import "../dumps/lean434/ids_wm_fu.ndjson" 61 64.
Unset Lean Lazy Instantiation.
Unset Lean Upfront Instantiation.
