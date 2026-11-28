From LeanImport Require Import Lean.

(* Rows X-prop and X-prop-unknown of the Rocq ids (README.md, "Rocq ids", item 9), under Lean Lazy Instantiation:
   the exports of tests/ids_order_prop.v, nothing declared. Check (B) at save refuses RLIN.Pp.h (RLIN.Pp, a
   proposition whose every field is a proof, is a record at instance 0) and RLIN.Pa.h (the importer cannot decide
   whether RLIN.Pa is one: the type of its field 0 is not read from its head), each with its message: the outcome
   of tests/ids_order_prop.v, without lazy mode. *)
Set Lean Error Mode "Skip".
Set Lean Lazy Instantiation.
Redirect "ids_order_prop_lazy_a.log" Lean Import "../dumps/lean434/ids_pp.ndjson".
Redirect "ids_order_prop_lazy.log" Lean Import "../dumps/lean434/ids_pp_h.ndjson".
Unset Lean Lazy Instantiation.
Redirect "ids_order_prop_lazy_map.log" Lean Print Ids.
