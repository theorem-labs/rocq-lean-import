From LeanImport Require Import Lean.

(* Lean Transport Check Charges (README) on the exports of the transport tests: transport_work.ndjson
   (tests/transport_work.v), nat_budget_total.ndjson (tests/nat_transport_total.v) and fin_shape_work.ndjson
   (tests/fin_transport_shape.v), each whole, at the default step budget, so that the proofs of the Nat holes
   ([nat_eq_proof], with the certificates [certify] builds for it) and of the Fin holes ([fin_eq_proof]),
   and the statements of their lemmas ([hole_lemma]), are each checked against the steps they charged
   (gcurl-table-g-p.md §1.5, §2g). No entry is refused for a charge; instances (766), D1's three entries
   (1145, 1266, 1389) and parameters_equal (9036) cast as without the option. tests/transport_check.expect
   checks the logs. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 60.
Set Lean Transport Check Charges.
Redirect "transport_check_work.log" Lean Import "../dumps/lean434/transport_work.ndjson".
Redirect "transport_check_total.log" Lean Import "../dumps/lean434/nat_budget_total.ndjson".
Redirect "transport_check_shape.log" Lean Import "../dumps/lean434/fin_shape_work.ndjson".
Unset Lean Transport Check Charges.
