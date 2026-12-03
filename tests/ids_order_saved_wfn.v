From LeanImport Require Import Lean.

(* A library of row X-lazy-inst-f of the Rocq ids (README.md, "Rocq ids", item 9), the twin of ids_order_saved_wf
   without lazy mode: it declares RLIN.Wm.f (dumps/lean434/ids_wm_fu.ndjson, line 55) at instance 0 and, for
   RLIN.useWmf1 (line 58), at instance 1, holding no key conflict. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_wfn.log" Lean Import "../dumps/lean434/ids_wm_fu.ndjson" 1 59.
Redirect "ids_order_saved_wfn_map.log" Lean Print Ids.
