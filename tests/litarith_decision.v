From LeanImport Require Import Lean.

(* The decide gate and held decisions (README, "Transport of proof arguments across Nat literals"):
   dumps/lean434/decision.ndjson, the definitions and theorems of dumps/lean434/src/RLI434Decision.lean, imported
   whole under the head's limits.
   - Cast, with the lemma each transported line names: gate_dec (2159) and gate_dec_sym (2164), the decide gate on a
     decide of Int values behind definitions; dec_t1_up (2330) and dec_t1_down (2343), max with a decision that holds
     and one that does not; dec_t2_ud (2352), dec_t2_rep (2360), dec_n_keys (2396) and dec_t3 (2372), decisions
     inside decisions (two and three levels, the memo keeping two propositions apart); dec_t4 (2386), four levels,
     whose pair needs 607,716 steps (counters of this file), more than the cap of 400000 that was the default
     before the cap of 36000000, so that it casts at the default; dec_lt_up (2479) and
     dec_lt_down (2494), Int.decLt; dec_hold_65536 (5808) and dec_hold_65537 (5821), at and above the held
     operation's bound; dec_inst (6021), a scrutinee that holds the operation while its proposition does not;
     dec_twice (6077), one decision term at two places.
   - No line, the entry declared: gate_res (1764), gate_res_sym (1768), gate_open (2187) and gate_noctor (2194), which
     the gate does not look at; dec_eq_true (3658), Int.decEq, which ends in Nat.beq on large operands (no decision
     is formed);
     dec_eq_false (3673); dec_nat (5778), a Nat comparison; dec_hold_65535 (5795), nothing held below the bound;
     dec_held (5990) and dec_held_if (6006), whose proposition holds a term the round would hold (no held decision).
   tests/litarith_decision.expect checks the log. *)
(* r5 log lacks: "litarith_decision.log" line 2159: RLI434L.gate_dec: 1 argument(s) transported (RLI434L_gate_dec__nat_eq_4) *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Redirect "litarith_decision.log" Lean Import "../dumps/lean434/decision.ndjson".
