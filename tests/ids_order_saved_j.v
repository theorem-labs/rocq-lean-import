From LeanImport Require Import Lean.
From Test Require ids_order_saved_b.

(* A sibling of row X-diamond of the Rocq ids (README.md, "Rocq ids", item 9): over its base ids_order_saved_b, it
   imports dumps/lean434/ids_use_p.ndjson, whose names other than RLIN.useP the base declared. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_j.log" Lean Import "../dumps/lean434/ids_use_p.ndjson".
