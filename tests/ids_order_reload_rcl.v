From LeanImport Require Import Lean.
From Test Require ids_order_saved_rcl.

(* Row X-rec-lazy of the Rocq ids (README.md, "Rocq ids", item 9): the library ids_order_saved_rcl saved the recursive
   RLIN.Rc under Lean Lazy Instantiation without declaring it. This module accepts def RLIN.Rc.v : Nat := Nat.zero,
   not in projection form (dumps/lean434/ids_rc_u.ndjson, line 62): RLIN.Rc is no record at instance 0. Then
   axiom RLIN.useRc : RLIN.Rc (line 64) asks for RLIN.Rc, which this module declares for the first time, and is
   accepted: what a library that loads a module holding the entry RLIN.Rc.v meets. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_rcl.log" Lean Import "../dumps/lean434/ids_rc_u.ndjson".
Redirect "ids_order_reload_rcl_map.log" Lean Print Ids.
