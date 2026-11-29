From LeanImport Require Import Lean.

(* A library of row X-require-exempt-own of the Rocq ids (README.md, "Rocq ids", item 9), the same as
   ids_order_saved_mf and loading neither it nor ids_order_saved_m1: it imports dumps/lean434/ids_wm_fg.ndjson up to
   the line after RLIN.Wm.f's (55), Nat and RLIN.Wm.f : Nat := Nat.zero, not in projection form, and no RLIN.Wm. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_mf2.log" Lean Import "../dumps/lean434/ids_wm_fg.ndjson" 1 56.
