From LeanImport Require Import Lean.

(* A library of the Rocq ids' order rows (README.md, "Rocq ids", item 9): it imports dumps/lean434/ids_wu_a.ndjson
   (RLIN.Wu at instance 0, its field keyed by name). tests/ids_order_reload_c.v and others load it. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_c.log" Lean Import "../dumps/lean434/ids_wu_a.ndjson".
