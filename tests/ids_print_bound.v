From LeanImport Require Import Lean.

(* Row P-bound of the Rocq ids (README.md, "Rocq ids", the introduction, and the command Lean Print Ids): lines 1-5697
   of dumps/lean434/fin_values.ndjson hold the predeclared Nat.le (line 221) and Lean's theorem Nat.le_refl (line
   5697), whose id Nat_le_refl is also the name of LeanImport.Lean's constructor Nat_le_refl, the constant the import
   binds Nat.le.refl to. Lean Print Ids lists both, the library's with the tag bound, and does not fail: the two
   constants share a name but not a module. In this module the short name Nat_le_refl is the theorem's.
   tests/ids_print_bound.expect checks the logs. *)
Set Lean Error Mode "Skip".
Lean Import "../dumps/lean434/fin_values.ndjson" 1 5698.
Redirect "ids_print_bound_map.log" Lean Print Ids.
Redirect "ids_print_bound_about.log" About Nat_le_refl.
