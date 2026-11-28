From LeanImport Require Import Lean.

(* A library of row X-require-conflict-3 of the Rocq ids (README.md, "Rocq ids", item 9), which never loads
   ids_order_saved_m1: it imports dumps/lean434/ids_wm_b.ndjson up to the line before RLIN.Wm.f's (65), whose pass
   holds RLIN.Wm.f, not in projection form: field f keyed by index, field g by name, and no entry RLIN.Wm.f. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_m2.log" Lean Import "../dumps/lean434/ids_wm_b.ndjson" 1 65.
