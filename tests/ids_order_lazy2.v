From LeanImport Require Import Lean.

(* Row X-lazy of the Rocq ids (README.md, "Rocq ids", item 9), its second order: as tests/ids_order_lazy.v, the
   export that first asks for RLIN.Wk (ids_wk_r.ndjson) holding RLIN.Wk.v after that entry. The same keys and the
   same ids as the first order: field 0 of RLIN.Wk keyed by name, from RLIN.Wk's own export, whatever the order of
   the declaring export's lines; and RLIN.Wk.v is refused when it is saved, as it is without lazy mode. *)
Set Lean Error Mode "Skip".
Set Lean Lazy Instantiation.
Redirect "ids_order_lazy2_a.log" Lean Import "../dumps/lean434/ids_wk_a.ndjson".
Unset Lean Lazy Instantiation.
Redirect "ids_order_lazy2.log" Lean Import "../dumps/lean434/ids_wk_r.ndjson".
Check RLIN_Wk_v__i1.
Check RLIN_useWk.
Redirect "ids_order_lazy2_map.log" Lean Print Ids.
