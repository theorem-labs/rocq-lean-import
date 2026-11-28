From LeanImport Require Import Lean.
From Test Require ids_order_saved_l1.

(* Row X-lazy-own of the Rocq ids (README.md, "Rocq ids", item 9): a library saved RLIN.Wk undeclared under Lean Lazy
   Instantiation, its field keyed by name (ids_order_saved_l1); this module then imports ids_wk_b.ndjson, whose
   RLIN.Wk.v, not in projection form, is an entry of its own (RLIN.Wk is declared at no instance), and whose
   RLIN.useWk asks for RLIN.Wk at instance 1. RLIN.Wk's first declaration finds the entry of this module for a field
   the library's keys key by name, and refuses RLIN.Wk, as a library that loads this module does. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_lazy_own.log" Lean Import "../dumps/lean434/ids_wk_b.ndjson".
Redirect "ids_order_lazy_own_map.log" Lean Print Ids.
