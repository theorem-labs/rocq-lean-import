From LeanImport Require Import Lean.

(* A taken lemma id at the outer lemma of a pair whose held decision has a lemma of its own, in an entry with several
   held-decision arguments (README, "Rocq ids", item 8): RLI434D_two_args__nat_eq_5 declared, then
   dumps/lean434/data.ndjson's lines before two_args (1 to 2062), then two_args (2063): the third pair casts and its
   lemma, the id after the nested lemmas (_1 to _3) and the decision's (_4), is refused, its message names the id;
   the other arguments cast. The third pair needs 34,308 steps: at 34307 it is declined and two arguments
   cast; at 34308, 34309 and the default cap three arguments cast. Each cap row imports the entry under
   Succeed, so that each sees the same state; each Pair Cap line carries #[warnings="-unknown-option"], as in
   tests/litarith_budget.v. tests/litarith_data_taken5.expect checks the logs. *)
(* r5 log lacks: "litarith_data_taken5_at.log" line 2063: RLI434D.two_args: 3 argument(s) transported (RLI434D_data_ok__proof_1__s7s7ls8ll__nat_eq_5, RLI434D_two_args__nat_eq_6) *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Definition RLI434D_two_args__nat_eq_5 := 0.
Redirect "litarith_data_taken5_lib.log" Lean Import "../dumps/lean434/data.ndjson" 1 2063.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 34307.
Redirect "litarith_data_taken5_lo.log" Succeed Lean Import "../dumps/lean434/data.ndjson" 2063 2064.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 34308.
Redirect "litarith_data_taken5_at.log" Succeed Lean Import "../dumps/lean434/data.ndjson" 2063 2064.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 34309.
Redirect "litarith_data_taken5_hi.log" Succeed Lean Import "../dumps/lean434/data.ndjson" 2063 2064.
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.
Redirect "litarith_data_taken5.log" Lean Import "../dumps/lean434/data.ndjson" 2063 2064.

(* r5 error: The reference RLI434D_two_args__nat_eq_6 was not found *)
Check RLI434D_two_args__nat_eq_6.
