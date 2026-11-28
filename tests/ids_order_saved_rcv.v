From LeanImport Require Import Lean.
From Test Require ids_order_saved_rc.

(* Row X-rec of the Rocq ids (README.md, "Rocq ids", item 9), its module: it loads ids_order_saved_rc, whose
   recursive RLIN.Rc keys its field v by name and has no projection, and imports ids_rc_v.ndjson, whose
   RLIN.Rc.v : Nat := Nat.zero is not in projection form. RLIN.Rc is no record at instance 0, so check (B) does
   not apply: RLIN.Rc.v is the entry RLIN_Rc_v, here and in tests/ids_order_reload_rc.v, which loads this module. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_rcv.log" Lean Import "../dumps/lean434/ids_rc_v.ndjson".
Redirect "ids_order_saved_rcv_map.log" Lean Print Ids.
