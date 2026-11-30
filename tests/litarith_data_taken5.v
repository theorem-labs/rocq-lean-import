From LeanImport Require Import Lean.

(* A taken lemma id at the outer lemma of a pair whose held decision has a lemma of its own, in an entry with several
   held-decision arguments (README, "Rocq ids", item 8): RLI434D_two_args__nat_eq_5 declared, then
   dumps/lean434/data.ndjson's lines before two_args (1 to 2062), then two_args (2063): the third pair casts and its
   lemma, the id after the nested lemmas (_1 to _3) and the decision's (_4), is refused, its message names the id;
   the other arguments cast. The third pair needs 36,606 steps (counters of this file): at the cap 36605 it is
   declined and two arguments are transported, at 36606 and 36607 three (the transported line gains an argument and
   the second pair's lemma _6), and then at the default cap (an importer that places no lemma for the decision casts
   at most one argument at these caps, and at the default four, with _5 free). Each cap row imports the entry under
   Succeed, so that each sees the same state; each Pair Cap line carries #[warnings="-unknown-option"], as in
   tests/litarith_budget.v. tests/litarith_data_taken5.expect checks the logs. *)
(* r5 log lacks: "litarith_data_taken5_at.log" line 2063: RLI434D.two_args: 3 argument(s) transported (RLI434D_data_ok__proof_1__s7s7ls8ll__nat_eq_5, RLI434D_two_args__nat_eq_6) *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Definition RLI434D_two_args__nat_eq_5 := 0.
Redirect "litarith_data_taken5_lib.log" Lean Import "../dumps/lean434/data.ndjson" 1 2063.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 36605.
Redirect "litarith_data_taken5_lo.log" Succeed Lean Import "../dumps/lean434/data.ndjson" 2063 2064.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 36606.
Redirect "litarith_data_taken5_at.log" Succeed Lean Import "../dumps/lean434/data.ndjson" 2063 2064.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 36607.
Redirect "litarith_data_taken5_hi.log" Succeed Lean Import "../dumps/lean434/data.ndjson" 2063 2064.
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.
Redirect "litarith_data_taken5.log" Lean Import "../dumps/lean434/data.ndjson" 2063 2064.

(* r5 error: The reference RLI434D_two_args__nat_eq_6 was not found *)
Check RLI434D_two_args__nat_eq_6.
