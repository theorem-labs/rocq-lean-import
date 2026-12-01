From LeanImport Require Import Lean.

(* Lean Transport Check Charges (README) at open places: dumps/lean434/litarith_open.ndjson (tests/litarith_open.v),
   all its lines, imported with the option on: every builder of these casts (the argument's own cast along a motive
   over its type, the expected type's casts, the lemmas' statements and proofs, eq_sym of the expected type's side)
   is checked against the steps it charged; no entry is refused for a charge, and the rows cast as without the
   option. The argument's own cast pays for each value it places and keeps room only for the sub-term that value
   replaces: o_own_big's value is larger than its sub-term, and o_own_two's first value is placed in the motive of
   the second cast. o_rel_a is imported alone at 20 s and o_rel_b times out at 10 s, as in tests/litarith_open.v.
   tests/litarith_open_check.expect checks the logs. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Set Lean Transport Check Charges.
Redirect "litarith_open_check.log" Lean Import "../dumps/lean434/litarith_open.ndjson" 1 22666.
Set Lean Entry Timeout 20.
Redirect "litarith_open_check_rel_a.log" Lean Import "../dumps/lean434/litarith_open.ndjson" 22666 22667.
Set Lean Entry Timeout 10.
Redirect "litarith_open_check_2.log" Lean Import "../dumps/lean434/litarith_open.ndjson" 22667.

(* o_big's lemma is declared with the charges checked: before open places the row is skipped and the id is not
   (ci/build-9.2-cut.sh --revert-fix). *)
(* r5 error: The reference RLI434O_o_big__nat_eq_2 was not found *)
Check RLI434O_o_big__nat_eq_2.
