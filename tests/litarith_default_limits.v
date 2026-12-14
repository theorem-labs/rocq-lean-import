From LeanImport Require Import Lean.

(* The default limits of the transport pass (README, "Lean Transport Pair Cap" and "Lean Transport Step Budget"):
   the pair cap, 36,000,000 steps, and the part budget, 40,000,000 steps, which is above the cap by more than the
   argument does beside its pair. dumps/lean434/litarith_cap.ndjson is dumps/lean434/litarith.ndjson (lines 1 to
   27818) with the lines of its row in dumps/lean434/README.md after them: the definitions lp, mk_lp' and mk_lp, and
   four theorems written by a script. Each theorem passes a proof of Q 65536 (wrapped mk_lp a b c) where
   Q 65536 mk_lp' is expected. The row of litarith_cap.ndjson in dumps/lean434/README.md gives the wrapper chain of
   each theorem. The pair evaluates
   lp a b, two nested recursions on unary literals that count about 100 steps for each of a times b, and the
   held subtraction 65536 - 31, so that one pair counts tens of millions of steps.
   - The cap's default: lp_cap (line 27936) needs exactly 36,000,000 steps and casts, as at cap_hi (36,000,001)
     but not at cap_lo (35,999,999). lp_cap1 (line 27961) needs 36,000,001 and is declined at the default
     without a stop or refusal; at 36,000,001 it casts.
   - The budget's default, with the cap out of the way: the argument of lp_part (line 27976) has a part of
     exactly 40,000,000 steps (its pair and the steps beside it) and casts; lp_part1 (line 27990),
     has a part over 40,000,000 steps and stops. At budgets 39,999,999 and 40,000,001, lp_part stops and casts respectively.
     The part of lp_part's argument is a count of the whole pass, so it moved with the rule of dependent places (README,
     "Transport of proof arguments across Nat literals"), which reads the argument's types before it casts: by 25 steps,
     and by one more for the charges of the lists a walk carries. The wrappers of lp_part's hypothesis were chosen again
     (idl2, idl3 and four idl, dumps/lean434/README.md, row litarith_cap.ndjson) to bring the part back to exactly
     40,000,000; the budget, a production default, is not the knob. The wrappers of lp_cap and lp_cap1 were chosen
     again the same way, to bring their needs back to 36,000,000 and 36,000,001: the pair cap, also a production
     default, is not the knob.
   Each import runs under Succeed, so that each sees the same state (an entry's count depends on the lemmas declared
   before it). The default budget is above the default cap, so that a pair over the cap is declined and the pass
   goes on with the entry's other places (tests/transport_work.v: collision_aba keeps its cast beside a declined
   pair); the Set Lean Transport Step Budget 36000000 of the same rows would stop lp_cap's pass before its pair
   passes the cap. tests/litarith_default_limits.expect checks the logs. *)
(* r5 log lacks: "litarith_default_limits_cap.log" line 27936: RLI434L.lp_cap: 1 argument(s) transported (RLI434L_lp_cap__nat_eq_2) *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 60.
Redirect "litarith_default_limits_lib.log" Lean Import "../dumps/lean434/litarith_cap.ndjson" 1 23879.
Redirect "litarith_default_limits_defs_0.log" Lean Import "../dumps/lean434/litarith_cap.ndjson" 25870 25871.
Redirect "litarith_default_limits_defs_1.log" Lean Import "../dumps/lean434/litarith_cap.ndjson" 25876 25877.
Redirect "litarith_default_limits_defs_2.log" Lean Import "../dumps/lean434/litarith_cap.ndjson" 25884 25885.
Redirect "litarith_default_limits_defs_3.log" Lean Import "../dumps/lean434/litarith_cap.ndjson" 27767 27768.
Redirect "litarith_default_limits_defs_4.log" Lean Import "../dumps/lean434/litarith_cap.ndjson" 27833 27834.
Redirect "litarith_default_limits_defs_5.log" Lean Import "../dumps/lean434/litarith_cap.ndjson" 27843 27844.
Redirect "litarith_default_limits_defs_6.log" Lean Import "../dumps/lean434/litarith_cap.ndjson" 27859 27860.
Redirect "litarith_default_limits_defs_7.log" Lean Import "../dumps/lean434/litarith_cap.ndjson" 27877 27910.
Redirect "litarith_default_limits_cap.log" Succeed Lean Import "../dumps/lean434/litarith_cap.ndjson" 27936 27937.
Set Lean Transport Pair Cap 35999999.
Redirect "litarith_default_limits_cap_lo.log" Succeed Lean Import "../dumps/lean434/litarith_cap.ndjson" 27936 27937.
Set Lean Transport Pair Cap 36000001.
Redirect "litarith_default_limits_cap_hi.log" Succeed Lean Import "../dumps/lean434/litarith_cap.ndjson" 27936 27937.
Unset Lean Transport Pair Cap.
Redirect "litarith_default_limits_cap1.log" Succeed Lean Import "../dumps/lean434/litarith_cap.ndjson" 27961 27962.
Set Lean Transport Pair Cap 36000001.
Redirect "litarith_default_limits_cap1_set.log" Succeed Lean Import "../dumps/lean434/litarith_cap.ndjson" 27961 27962.
Set Lean Transport Pair Cap 4611686018427387903.
Redirect "litarith_default_limits_part.log" Succeed Lean Import "../dumps/lean434/litarith_cap.ndjson" 27976 27977.
Redirect "litarith_default_limits_part1.log" Succeed Lean Import "../dumps/lean434/litarith_cap.ndjson" 27990 27991.
Set Lean Transport Step Budget 39999999.
Redirect "litarith_default_limits_part_lo.log" Succeed Lean Import "../dumps/lean434/litarith_cap.ndjson" 27976 27977.
Set Lean Transport Step Budget 40000001.
Redirect "litarith_default_limits_part_hi.log" Succeed Lean Import "../dumps/lean434/litarith_cap.ndjson" 27976 27977.
Unset Lean Transport Step Budget.
Unset Lean Transport Pair Cap.

Redirect "litarith_default_limits_kept.log" Lean Import "../dumps/lean434/litarith_cap.ndjson" 27936 27937.
(* r5 error: The reference RLI434L_lp_cap__nat_eq_2 was not found *)
Check RLI434L_lp_cap__nat_eq_2.
