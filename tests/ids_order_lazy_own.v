From LeanImport Require Import Lean.
From Test Require ids_order_saved_l1.

(* Row X-lazy-own of the Rocq ids (README.md, "Rocq ids", item 9): a library saved RLIN.Wk undeclared under Lean Lazy
   Instantiation, its field keyed by name (ids_order_saved_l1); this module then imports ids_wk_b.ndjson, whose
   RLIN.Wk.v is not in projection form. RLIN.Wk.v is refused when it is saved, as without lazy mode (there the
   library declares RLIN.Wk at instance 0 and name_for refuses it), and RLIN.useWk then declares RLIN.Wk at
   instance 1 with the library's keys. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_lazy_own.log" Lean Import "../dumps/lean434/ids_wk_b.ndjson".
Redirect "ids_order_lazy_own_map.log" Lean Print Ids.
