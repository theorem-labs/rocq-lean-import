From LeanImport Require Import Lean.

(* Lean Transport Check Charges (README) at the casts of lets: the rows l_* of dumps/lean434/litarith_open.ndjson
   (tests/litarith_let.v), imported with the option on after the lines before them: a let's cast is built by the
   builders of an argument's cast, and each is checked against the steps it charged; no entry is refused for a
   charge, and the rows cast as without the option. The lines before the let rows hold o_rel_a, imported alone at
   20 s, and o_rel_b, which times out at 10 s, as in tests/litarith_open.v. tests/litarith_let_check.expect checks
   the log. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Redirect "litarith_let_check_lib.log" Lean Import "../dumps/lean434/litarith_open.ndjson" 1 22666.
Set Lean Entry Timeout 20.
Redirect "litarith_let_check_lib_rel_a.log" Lean Import "../dumps/lean434/litarith_open.ndjson" 22666 22667.
Set Lean Entry Timeout 10.
Redirect "litarith_let_check_lib_2.log" Lean Import "../dumps/lean434/litarith_open.ndjson" 22667 23414.
Set Lean Transport Check Charges.
Redirect "litarith_let_check.log" Lean Import "../dumps/lean434/litarith_open.ndjson" 23414.

(* l_pair's lemma is declared with the charges checked: before lets are cast the row is skipped and the id is not
   (ci/build-9.2-cut.sh --revert-fix). *)
(* r5 error: The reference RLI434O_l_pair__nat_eq_2 was not found *)
Check RLI434O_l_pair__nat_eq_2.
