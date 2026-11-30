From LeanImport Require Import Lean.

(* The decide gate and held decisions (README, "Transport of proof arguments across Nat literals"):
   dumps/lean434/decision.ndjson, the definitions and theorems of dumps/lean434/src/RLI434Decision.lean, imported
   under the head's limits: lines 1 to 2385, then the rows of dec_t4 below, then lines 2386 to the end.
   - Cast, with the lemma each transported line names: gate_dec (2159) and gate_dec_sym (2164), the decide gate on a
     decide of Int values behind definitions; dec_t1_up (2330) and dec_t1_down (2343), max with a decision that holds
     and one that does not; dec_t2_ud (2352), dec_t2_rep (2360), dec_n_keys (2396) and dec_t3 (2372), decisions
     inside decisions (two and three levels, the memo keeping two propositions apart); dec_t4 (2386), four levels;
     dec_lt_up (2479) and dec_lt_down (2494), Int.decLt; dec_hold_65536 (5808) and dec_hold_65537 (5821), at and
     above the held operation's bound; dec_inst (6021), a scrutinee that holds the operation while its proposition
     does not; dec_twice (6077), one decision term at two places. Each valued decision's own lemma (its constructor
     = its scrutinee) takes an id of its entry, so a transported line names the id after them; a decision met again
     in its pair (in a later round, or in the nested evaluation of another decision) is not valued again.
   - No line, the entry declared: gate_res (1764), gate_res_sym (1768), gate_open (2187) and gate_noctor (2194), which
     the gate does not look at; dec_eq_true (3658), Int.decEq, which ends in Nat.beq on large operands (no decision
     is formed);
     dec_eq_false (3673); dec_nat (5778), a Nat comparison; dec_hold_65535 (5795), nothing held below the bound;
     dec_held (5990) and dec_held_if (6006), whose proposition holds a term the round would hold (no held decision).
   - The pair's cap and the part's budget at dec_t4's need, after the lines before it, each import under Succeed so
     that each sees the same state: its pair needs 290,154 steps (counters of this file; a decision it meets again
     in the pair is not valued again, and the literals of its normal forms are not walked), so
     at the cap 290153 the pair is declined and no line is written, at 290154 and 290155 it casts; its argument's
     part is 307,043 steps, so at the budget 307042 the pass stops, at 307043 and 307044 it casts. Each Pair Cap line
     carries #[warnings="-unknown-option"], as in tests/litarith_budget.v.
   tests/litarith_decision.expect checks the logs. *)
(* r5 log lacks: "litarith_decision.log" line 2159: RLI434L.gate_dec: 1 argument(s) transported (RLI434L_gate_dec__nat_eq_5) *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Redirect "litarith_decision.log" Lean Import "../dumps/lean434/decision.ndjson" 1 2386.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 290153.
Redirect "litarith_decision_t4_cap_lo.log" Succeed Lean Import "../dumps/lean434/decision.ndjson" 2386 2387.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 290154.
Redirect "litarith_decision_t4_cap_at.log" Succeed Lean Import "../dumps/lean434/decision.ndjson" 2386 2387.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 290155.
Redirect "litarith_decision_t4_cap_hi.log" Succeed Lean Import "../dumps/lean434/decision.ndjson" 2386 2387.
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.
Set Lean Transport Step Budget 307042.
Redirect "litarith_decision_t4_part_stop.log" Succeed Lean Import "../dumps/lean434/decision.ndjson" 2386 2387.
Set Lean Transport Step Budget 307043.
Redirect "litarith_decision_t4_part.log" Succeed Lean Import "../dumps/lean434/decision.ndjson" 2386 2387.
Set Lean Transport Step Budget 307044.
Redirect "litarith_decision_t4_part_over.log" Succeed Lean Import "../dumps/lean434/decision.ndjson" 2386 2387.
Unset Lean Transport Step Budget.
(* dec_inst (line 6021) took 8.709 s in one plain-build run (the kernel converts unary 70000 * 2 against 140000 in
   the lemma check): 30 s leaves more than three times that time on a slower runner, and 10 s is restored after. *)
Set Lean Entry Timeout 30.
Redirect "litarith_decision_2.log" Lean Import "../dumps/lean434/decision.ndjson" 2386.
Set Lean Entry Timeout 10.

(* r5 error: The reference RLI434L_gate_dec__nat_eq_5 was not found *)
Check RLI434L_gate_dec__nat_eq_5.
