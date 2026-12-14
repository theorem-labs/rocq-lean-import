From LeanImport Require Import Lean.

(* Row X-lazy-range of the Rocq ids (README.md, "Rocq ids", item 9): under Lean Lazy Instantiation, a range of
   ids_wk_b.ndjson that stops before RLIN.Wk.v (line 159) saves RLIN.Wk undeclared. The keys are decided from the
   pass of its whole export, which holds RLIN.Wk.v, not in projection form: field 0 keyed by index. An export that
   asks for RLIN.Wk and holds no RLIN.Wk.v (ids_wk_u.ndjson, RLIN.useWk at instance 1) declares RLIN.Wk with those
   keys, and the rest of ids_wk_b.ndjson then imports RLIN.Wk.v as an entry of its own. *)
Set Lean Error Mode "Skip".
Set Lean Lazy Instantiation.
Redirect "ids_order_lazy_range_a.log" Lean Import "../dumps/lean434/ids_wk_b.ndjson" 1 159.
Unset Lean Lazy Instantiation.
Redirect "ids_order_lazy_range_u.log" Lean Import "../dumps/lean434/ids_wk_u.ndjson".
Redirect "ids_order_lazy_range_b.log" Lean Import "../dumps/lean434/ids_wk_b.ndjson" 159.
Check RLIN_Wk__m0i1.
Check RLIN_Wk_v.
Check RLIN_useWk.
Redirect "ids_order_lazy_range_map.log" Lean Print Ids.
