From LeanImport Require Import Lean.

(* Row X-lazy-require of the Rocq ids (README.md, "Rocq ids", item 9), its first order: under Lean Lazy
   Instantiation, RLIN.Wk's export (ids_wk_a.ndjson) saves RLIN.Wk undeclared, its field keyed by name; then a
   library that never loaded this module brings an entry RLIN.Wk.v, not in projection form (ids_order_saved_wkv).
   As without lazy mode, the Require warns, and the export that then asks for RLIN.Wk at instance 1
   (ids_wk_u.ndjson, RLIN.useWk) is refused. *)
Set Lean Error Mode "Skip".
Set Lean Lazy Instantiation.
Redirect "ids_order_lazy_require_a.log" Lean Import "../dumps/lean434/ids_wk_a.ndjson".
Unset Lean Lazy Instantiation.
Redirect "ids_order_lazy_require_require.log" From Test Require ids_order_saved_wkv.
Redirect "ids_order_lazy_require.log" Lean Import "../dumps/lean434/ids_wk_u.ndjson".
Redirect "ids_order_lazy_require_map.log" Lean Print Ids.
