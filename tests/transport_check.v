From LeanImport Require Import Lean.

(* Lean Transport Check Charges (README) on the exports of the transport tests: transport_work.ndjson
   (tests/transport_work.v), nat_budget_total.ndjson (tests/nat_transport_total.v) and fin_shape_work.ndjson
   (tests/fin_transport_shape.v), each whole, at the default step budget, so that the proofs of the Nat holes
   ([nat_eq_proof], with the certificates [certify] builds for it) and of the Fin holes ([fin_eq_proof]),
   and the statements of their lemmas ([hole_lemma]), are each checked against the steps they charged
   (gcurl-table-g-p.md §1.5, §2g). No entry is refused for a charge; instances (766), D1's three entries
   (1145, 1266, 1389) and parameters_equal (9036) cast as without the option. bvfin.ndjson (tests/bvfin_transport.v)
   without its rows that get no Fin hole at width 16 or 32 (those the kernel or literal arithmetic outlasts the
   limit on): each BitVec pair's Fin cast, whose places gbv-table.md (F7) pays, checked as the builder
   cast_holes (Fin_hole), its lemma as fin_eq_proof and its statement as hole_lemma; the relevant cast of rel32 and
   relsp32 too. relcast.ndjson up to relhole_reverse (tests/relcast.v): h_pair's and relhole_reverse's relevant
   casts, a Fin hole cast with Rel holes, whose own terms are each checked (cast_holes (Fin_hole, x = z),
   (Fin_hole, x = va), (Fin_hole, eq_refl x), (Rel_hole): gbv-table.md, F7). Every Nat and Val hole's cast is checked
   as cast_holes (Nat_hole) and cast_holes (Val_hole) (gbv-table.md, F8). tests/transport_check.expect checks the
   logs. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 60.
Set Lean Transport Check Charges.
Redirect "transport_check_work.log" Lean Import "../dumps/lean434/transport_work.ndjson".
Redirect "transport_check_total.log" Lean Import "../dumps/lean434/nat_budget_total.ndjson".
Redirect "transport_check_shape.log" Lean Import "../dumps/lean434/fin_shape_work.ndjson".
Redirect "transport_check_bvfin.log" Lean Import "../dumps/lean434/bvfin.ndjson" 1 21285.
Redirect "transport_check_bvfin_lit.log" Lean Import "../dumps/lean434/bvfin.ndjson" 21324 21378.
Redirect "transport_check_bvfin_rel.log" Lean Import "../dumps/lean434/bvfin.ndjson" 21419 21728.
Redirect "transport_check_relcast.log" Lean Import "../dumps/lean434/relcast.ndjson" 1 15840.
Unset Lean Transport Check Charges.
