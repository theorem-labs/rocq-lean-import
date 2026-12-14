From LeanImport Require Import Lean.
From Test Require ids_order_saved_a2.

(* A library of row X-view-3 of the Rocq ids (README.md, "Rocq ids", item 9): its dependency roots are
   ids_order_saved_a2 and ids_order_saved_b; ids_order_saved_a is in its closure through ids_order_saved_a2 only. *)
Set Lean Error Mode "Skip".
From Test Require ids_order_saved_b.
Redirect "ids_order_saved_e3.log" Lean Import "../dumps/lean434/ids_use_p.ndjson".
