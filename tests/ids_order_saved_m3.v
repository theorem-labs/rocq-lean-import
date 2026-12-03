From LeanImport Require Import Lean.

(* A library of row X-require-conflict-3 of the Rocq ids (README.md, "Rocq ids", item 9), which loads neither
   ids_order_saved_m1 nor ids_order_saved_m2: it imports dumps/lean434/ids_wm.ndjson up to the line before
   RLIN.Wm.f's (65), whose pass holds RLIN.Wm.f and RLIN.Wm.g, neither in projection form: both fields keyed by
   index, no entry of their names. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_m3.log" Lean Import "../dumps/lean434/ids_wm.ndjson" 1 65.
