From LeanImport Require Import Lean.

(* A library of row X-require-exempt of the Rocq ids (README.md, "Rocq ids", item 9), which never loads
   ids_order_saved_m1: it imports dumps/lean434/ids_wm_fg.ndjson up to the line after RLIN.Wm.f's (55), Nat and
   RLIN.Wm.f : Nat := Nat.zero, not in projection form, and no RLIN.Wm; RLIN.Wm.f is declared at instance 0. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_mf.log" Lean Import "../dumps/lean434/ids_wm_fg.ndjson" 1 56.
Redirect "ids_order_saved_mf_map.log" Lean Print Ids.
