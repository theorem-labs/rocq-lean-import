From LeanImport Require Import Lean.

(* Row X-diamond of the Rocq ids (README.md, "Rocq ids", item 9): two siblings over one base hold the base's values
   for every name they share; loading both records no conflict and warns nothing (the warning is an error here). *)
Set Warnings "+lean-import-conflict".
From Test Require ids_order_saved_j.
From Test Require ids_order_saved_k.
Redirect "ids_order_reload_jk_map.log" Lean Print Ids.
