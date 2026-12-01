From LeanImport Require Import Lean.

(* A taken lemma id at the outer lemma of a pair whose held decision has a lemma of its own (README, "Rocq ids", item
   8): dumps/lean434/combine.ndjson's lines before comb_min_false (1 to 2231), then RLI434CB_comb_min_false__nat_eq_5
   declared, the id of the pair's own lemma after the nested lemmas (_1 to _3) and the decision's (_4), then
   comb_min_false (2232): the pair casts and its lemma is refused, the message names the id, and the argument keeps
   Lean's term (no transported line). Its pair needs 42,391 steps (counters of this file): at the cap 42390 it is
   declined and no line is written, at 42391 and 42392 the lemma is refused, and then at the default cap (an importer
   that places no lemma for the decision gives the pair's lemma _4 and casts with _5 free). The pair needed 42,422
   steps before open places, as in tests/litarith_combine.v. Each cap row imports the entry under Succeed, so that
   each sees the same state; each Pair Cap line carries #[warnings="-unknown-option"], as in tests/litarith_budget.v.
   tests/litarith_combine_taken5.expect checks the logs. *)
(* r5 log lacks: "litarith_combine_taken5.log" line 2232: RLI434CB.comb_min_false: the generated lemma RLI434CB_comb_min_false__nat_eq_5 is refused: its Rocq id is already declared in this module *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Redirect "litarith_combine_taken5_lib.log" Lean Import "../dumps/lean434/combine.ndjson" 1 2232.
Definition RLI434CB_comb_min_false__nat_eq_5 := 0.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 42390.
Redirect "litarith_combine_taken5_lo.log" Succeed Lean Import "../dumps/lean434/combine.ndjson" 2232 2233.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 42391.
Redirect "litarith_combine_taken5_at.log" Succeed Lean Import "../dumps/lean434/combine.ndjson" 2232 2233.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 42392.
Redirect "litarith_combine_taken5_hi.log" Succeed Lean Import "../dumps/lean434/combine.ndjson" 2232 2233.
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.
Redirect "litarith_combine_taken5.log" Lean Import "../dumps/lean434/combine.ndjson" 2232 2233.

Redirect "litarith_combine_taken5_kept.log" Lean Import "../dumps/lean434/combine.ndjson" 2233 2243.
(* r5 error: The reference RLI434CB_comb_min_true__nat_eq_3 was not found *)
Check RLI434CB_comb_min_true__nat_eq_3.
