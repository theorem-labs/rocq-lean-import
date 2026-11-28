From LeanImport Require Import Lean.

(* Row X-lazy of the Rocq ids (README.md, "Rocq ids", item 9), its first order: under Lean Lazy Instantiation,
   RLIN.Wk's export (ids_wk_a.ndjson, no entry RLIN.Wk.v) saves RLIN.Wk undeclared, its field keyed by name; the
   export that first asks for it (ids_wk_b.ndjson, RLIN.useWk at instance 1) holds RLIN.Wk.v, not in projection
   form, before that entry. RLIN.Wk.v is refused when it is saved, as it is without lazy mode (there RLIN.Wk is
   declared at instance 0 and name_for refuses it), and RLIN.Wk at instance 1 gets the saved keys, not
   ids_wk_b.ndjson's. *)
Set Lean Error Mode "Skip".
Set Lean Lazy Instantiation.
Redirect "ids_order_lazy_a.log" Lean Import "../dumps/lean434/ids_wk_a.ndjson".
Unset Lean Lazy Instantiation.
Redirect "ids_order_lazy.log" Lean Import "../dumps/lean434/ids_wk_b.ndjson".
Check RLIN_Wk_v__i1.
Check RLIN_useWk.
Redirect "ids_order_lazy_map.log" Lean Print Ids.
