From LeanImport Require Import Lean.

(* Rows X-record-max, X-record-imax and X-record-subst of the Rocq ids (README.md, "Rocq ids", item 9): check (B)'s
   record test on propositions whose sort or field type the importer reads from levels, under Lean Lazy
   Instantiation, where the save check alone decides (without lazy mode the declaration at save refuses first).
   dumps/lean434/ids_lv.ndjson saves RLIN.Pmx : Sort (max 0 0) and RLIN.Pim.{u} : Sort (imax u 0), propositions each
   with one field of type Nat, which is no proof, so neither is a record at instance 0; and RLIN.Ps : Prop, whose one
   field has the type RLIN.T.{0} of the axiom RLIN.T.{u} : Sort u, a proof once u is 0, so RLIN.Ps is a record. Their
   fields are keyed by name. ids_lv_f.ndjson then brings RLIN.Pmx.n, RLIN.Pim.n and RLIN.Ps.h, each : Nat :=
   Nat.zero, not in projection form: the first two are saved (importing ids_lv_f.ndjson again skips them as
   duplicates) and RLIN.Ps.h is refused. tests/ids_order_lv.expect checks the logs. *)
Set Lean Error Mode "Skip".
Set Lean Lazy Instantiation.
Redirect "ids_order_lv_a.log" Lean Import "../dumps/lean434/ids_lv.ndjson".
Redirect "ids_order_lv.log" Lean Import "../dumps/lean434/ids_lv_f.ndjson".
Redirect "ids_order_lv_again.log" Lean Import "../dumps/lean434/ids_lv_f.ndjson".
Unset Lean Lazy Instantiation.
