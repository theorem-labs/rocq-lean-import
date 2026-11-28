From LeanImport Require Import Lean.

(* Row X-lazy-require-0 of the Rocq ids (README.md, "Rocq ids", item 9), without lazy mode: RLIN.Wk's export
   (ids_wk_a.ndjson) declares RLIN.Wk at instance 0 when it saves it, its field keyed by name; then a library that
   never loaded this module brings an entry RLIN.Wk.v, not in projection form (ids_order_saved_wkv), and the Require
   warns. The export that then asks for RLIN.Wk at instance 0 (ids_wk_u0.ndjson, RLIN.useWk) is accepted, with the
   constant declared before the Require; tests/ids_order_lazy_require0.v meets the same under lazy mode. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_require0_a.log" Lean Import "../dumps/lean434/ids_wk_a.ndjson".
Redirect "ids_order_require0_require.log" From Test Require ids_order_saved_wkv.
Redirect "ids_order_require0.log" Lean Import "../dumps/lean434/ids_wk_u0.ndjson".
Redirect "ids_order_require0_map.log" Lean Print Ids.
