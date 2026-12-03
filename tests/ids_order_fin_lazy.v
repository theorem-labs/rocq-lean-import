From LeanImport Require Import Lean.

(* Row X-predeclared-field of the Rocq ids (README.md, "Rocq ids", item 9), under Lean Lazy Instantiation: lines
   1-234 of dumps/lean434/predeclared.ndjson save Fin (line 234), its fields keyed by name; then ids_fin_v.ndjson
   brings def Fin.val : Nat := Nat.zero, not in projection form (line 54), which is saved, as without lazy mode
   (tests/ids_order_fin.v): importing ids_fin_v.ndjson again skips it as a duplicate. *)
Set Lean Error Mode "Skip".
Set Lean Lazy Instantiation.
Redirect "ids_order_fin_lazy_a.log" Lean Import "../dumps/lean434/predeclared.ndjson" 1 235.
Redirect "ids_order_fin_lazy.log" Lean Import "../dumps/lean434/ids_fin_v.ndjson".
Redirect "ids_order_fin_lazy_again.log" Lean Import "../dumps/lean434/ids_fin_v.ndjson".
Unset Lean Lazy Instantiation.
