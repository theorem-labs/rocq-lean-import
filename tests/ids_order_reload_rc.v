From LeanImport Require Import Lean.
From Test Require ids_order_saved_rcv.

(* Row X-rec of the Rocq ids (README.md, "Rocq ids", item 9), its loader: it loads ids_order_saved_rcv (and so
   ids_order_saved_rc) and, RLIN.Rc being no record at instance 0, records no key conflict for the module's entry
   RLIN.Rc.v: the same outcome as the module's. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_reload_rc_map.log" Lean Print Ids.
