From LeanImport Require Import Lean.

(* A library of row X-lazy-inst-up of the Rocq ids (README.md, "Rocq ids", item 9), the twin of ids_order_saved_wup
   without lazy mode: under Lean Upfront Instantiation it declares RLIN.Wk (dumps/lean434/ids_wk_u.ndjson, line 83) at
   every instance, 1 included, though no entry asks for it, then the rest of the export but its last line
   (RLIN.useWk), without Lean Upfront Instantiation. *)
Set Lean Error Mode "Skip".
Set Lean Upfront Instantiation.
Redirect "ids_order_saved_wupn_a.log" Lean Import "../dumps/lean434/ids_wk_u.ndjson" 1 84.
Unset Lean Upfront Instantiation.
Redirect "ids_order_saved_wupn.log" Lean Import "../dumps/lean434/ids_wk_u.ndjson" 84 183.
Redirect "ids_order_saved_wupn_map.log" Lean Print Ids.
