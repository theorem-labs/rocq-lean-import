From LeanImport Require Import Lean.
From Test Require ids_order_saved_a.

(* A library of row X-view-2 of the Rocq ids, the other order: it loads ids_order_saved_a first, then imports
   dumps/lean434/ids_nowv.ndjson (RLIN.W keyed by index: the loaded entries hold RLIN.W.v) and ids_use_p.ndjson; it
   meets no conflict. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_f2_nowv.log" Lean Import "../dumps/lean434/ids_nowv.ndjson".
Redirect "ids_order_saved_f2.log" Lean Import "../dumps/lean434/ids_use_p.ndjson".
