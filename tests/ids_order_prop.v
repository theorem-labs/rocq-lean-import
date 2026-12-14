From LeanImport Require Import Lean.

(* Rows X-prop and X-prop-unknown of the Rocq ids (README.md, "Rocq ids", item 9), without lazy mode:
   dumps/lean434/ids_pp.ndjson holds the propositions RLIN.Pp, whose one field h : ∀ p : Prop, p is a proof, and
   RLIN.Pa, whose one field h : RLIN.Q has a type the importer cannot read from its head (RLIN.Q : RLIN.PropAlias, a
   definition of Prop); both fields keyed by name. ids_pp_h.ndjson then gives RLIN.Pp.h and RLIN.Pa.h, neither in
   projection form: both are refused (RLIN.Pp has that projection at instance 0, and name_for refuses its entry), as
   with lazy mode (tests/ids_order_prop_lazy.v). *)
Set Lean Error Mode "Skip".
Redirect "ids_order_prop_a.log" Lean Import "../dumps/lean434/ids_pp.ndjson".
Redirect "ids_order_prop.log" Lean Import "../dumps/lean434/ids_pp_h.ndjson".
Redirect "ids_order_prop_map.log" Lean Print Ids.
