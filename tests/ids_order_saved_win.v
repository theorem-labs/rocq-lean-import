From LeanImport Require Import Lean.

(* A library of row X-lazy-inst of the Rocq ids (README.md, "Rocq ids", item 9): it imports
   dumps/lean434/ids_wk_u.ndjson without lazy mode: it declares RLIN.Wk at instance 0, its field keyed by name, and
   RLIN.useWk, which asks for RLIN.Wk at instance 1, so it declares RLIN.Wk at instance 1 too (RLIN_Wk__i1), holding
   no key conflict; ids_order_saved_wi is its twin. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_win.log" Lean Import "../dumps/lean434/ids_wk_u.ndjson".
Redirect "ids_order_saved_win_map.log" Lean Print Ids.
