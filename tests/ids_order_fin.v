From LeanImport Require Import Lean.

(* Row X-predeclared-field of the Rocq ids (README.md, "Rocq ids", items 9 and 10), without lazy mode: lines 1-234 of
   dumps/lean434/predeclared.ndjson bind Fin (line 234) to LeanImport.Lean's, its fields keyed by name; then
   ids_fin_v.ndjson brings def Fin.val : Nat := Nat.zero, not in projection form (line 54). Fin is predeclared at
   instance 0, so check (B) does not apply: no key of Fin names a constant of the import, and Fin.val is declared
   under its own id; tests/ids_order_fin_lazy.v meets the same under lazy mode. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_fin_a.log" Lean Import "../dumps/lean434/predeclared.ndjson" 1 235.
Redirect "ids_order_fin.log" Lean Import "../dumps/lean434/ids_fin_v.ndjson".
Redirect "ids_order_fin_map.log" Lean Print Ids.
