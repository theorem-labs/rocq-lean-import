From LeanImport Require Import Lean.

(* Held Nat.beq / Nat.ble certificates, closed-equation decisions and refutations, decision chains
   (chain_decision), dependent fixpoint fuel (fix_wait_type and dependent_fix_value), and the entry gate
   (README, "Transport of proof arguments across Nat literals"): dumps/lean434/litarith_beq.ndjson
   (dumps/lean434/src/RLI434Beq.lean) and dumps/lean434/litarith_beq_planted.ndjson (planted wrong Nat.beq).
   - Comparisons at 65,535 / 65,536 / 65,537 (left, right, equal) and at 1,023 / 1,024 / 1,025 bits;
   - Dependent fuel: gcd_65535 and gcd_65536 cast; gcd_65534 does not;
   - Entry gate: data_arg gets no cast, prop_arg casts;
   - Closed-equation decisions and refutations at Nat (dnat), Bool (dbool), Int (dint);
   - Decision chains (open_chain, open_chain_f, open_big_128, open_big_256) and link limit
     (chain_links_15 casts, chain_links_16/17 do not, chain_links_t casts a held true decide);
   - Planted wrong Nat.beq (litarith_beq_planted.ndjson): kernel refuses planted_beq's generated lemma
     and keeps Lean's term;
   - Print Assumptions of beq_toN, ble_toN (closed) and bool_of_toN (definitional UIP);
   - Exact step-budget pins (N - 1 / N / N + 1) under Check Charges for representative rows.
   tests/litarith_beq.expect checks the logs. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 20.
Set Lean Transport Check Charges.
Redirect "litarith_beq_check.log" Succeed Lean Import "../dumps/lean434/litarith_beq.ndjson".
Redirect "litarith_beq_planted.log" Succeed Lean Import "../dumps/lean434/litarith_beq_planted.ndjson".
Redirect "litarith_beq.log" Lean Import "../dumps/lean434/litarith_beq.ndjson" 1 18281.
(* Pin beq_l_65536_f (3663) *)
Set Lean Transport Step Budget 3662.
Redirect "litarith_beq_b65536_lo.log" Succeed Lean Import "../dumps/lean434/litarith_beq.ndjson" 18281 18289.
Set Lean Transport Step Budget 3663.
Redirect "litarith_beq_b65536_at.log" Succeed Lean Import "../dumps/lean434/litarith_beq.ndjson" 18281 18289.
Set Lean Transport Step Budget 3664.
Redirect "litarith_beq_b65536_hi.log" Succeed Lean Import "../dumps/lean434/litarith_beq.ndjson" 18281 18289.
Unset Lean Transport Step Budget.
Redirect "litarith_beq_2.log" Lean Import "../dumps/lean434/litarith_beq.ndjson" 18281 19062.
(* Pin dnat_l_65536_f (103499) *)
Set Lean Transport Step Budget 103498.
Redirect "litarith_beq_dnat_lo.log" Succeed Lean Import "../dumps/lean434/litarith_beq.ndjson" 19062 19070.
Set Lean Transport Step Budget 103499.
Redirect "litarith_beq_dnat_at.log" Succeed Lean Import "../dumps/lean434/litarith_beq.ndjson" 19062 19070.
Set Lean Transport Step Budget 103500.
Redirect "litarith_beq_dnat_hi.log" Succeed Lean Import "../dumps/lean434/litarith_beq.ndjson" 19062 19070.
Unset Lean Transport Step Budget.
Redirect "litarith_beq_3.log" Lean Import "../dumps/lean434/litarith_beq.ndjson" 19062 19170.
(* dbool_f's comparison operands only unfold to literals; its false equation is still refuted. *)
Set Lean Transport Step Budget 34265.
Redirect "litarith_beq_dbool_lo.log" Succeed Lean Import "../dumps/lean434/litarith_beq.ndjson" 19170 19179.
Set Lean Transport Step Budget 34266.
Redirect "litarith_beq_dbool_at.log" Succeed Lean Import "../dumps/lean434/litarith_beq.ndjson" 19170 19179.
Set Lean Transport Step Budget 34267.
Redirect "litarith_beq_dbool_hi.log" Succeed Lean Import "../dumps/lean434/litarith_beq.ndjson" 19170 19179.
Unset Lean Transport Step Budget.
Redirect "litarith_beq_4.log" Lean Import "../dumps/lean434/litarith_beq.ndjson" 19170 19534.
(* Pin dint_f (81485) *)
Set Lean Transport Step Budget 81484.
Redirect "litarith_beq_dint_lo.log" Succeed Lean Import "../dumps/lean434/litarith_beq.ndjson" 19534 19549.
Set Lean Transport Step Budget 81485.
Redirect "litarith_beq_dint_at.log" Succeed Lean Import "../dumps/lean434/litarith_beq.ndjson" 19534 19549.
Set Lean Transport Step Budget 81486.
Redirect "litarith_beq_dint_hi.log" Succeed Lean Import "../dumps/lean434/litarith_beq.ndjson" 19534 19549.
Unset Lean Transport Step Budget.
Redirect "litarith_beq_5.log" Lean Import "../dumps/lean434/litarith_beq.ndjson" 19534 19691.
(* Pin open_chain (23518) *)
Set Lean Transport Step Budget 23517.
Redirect "litarith_beq_open_lo.log" Succeed Lean Import "../dumps/lean434/litarith_beq.ndjson" 19691 19704.
Set Lean Transport Step Budget 23518.
Redirect "litarith_beq_open_at.log" Succeed Lean Import "../dumps/lean434/litarith_beq.ndjson" 19691 19704.
Set Lean Transport Step Budget 23519.
Redirect "litarith_beq_open_hi.log" Succeed Lean Import "../dumps/lean434/litarith_beq.ndjson" 19691 19704.
Unset Lean Transport Step Budget.
Redirect "litarith_beq_6.log" Lean Import "../dumps/lean434/litarith_beq.ndjson" 19691 19911.
(* Pin chain_links_15 (15548) *)
Set Lean Transport Step Budget 15547.
Redirect "litarith_beq_chain_lo.log" Succeed Lean Import "../dumps/lean434/litarith_beq.ndjson" 19911 19918.
Set Lean Transport Step Budget 15548.
Redirect "litarith_beq_chain_at.log" Succeed Lean Import "../dumps/lean434/litarith_beq.ndjson" 19911 19918.
Set Lean Transport Step Budget 15549.
Redirect "litarith_beq_chain_hi.log" Succeed Lean Import "../dumps/lean434/litarith_beq.ndjson" 19911 19918.
Unset Lean Transport Step Budget.
Redirect "litarith_beq_7.log" Lean Import "../dumps/lean434/litarith_beq.ndjson" 19911.
Unset Lean Transport Check Charges.
(* r5 error: The reference RLI434B_beq_b_65536_t__nat_eq_1 was not found *)
Check RLI434B_beq_b_65536_t__nat_eq_1.
Redirect "litarith_beq_pa_beq_toN.log" Print Assumptions beq_toN.
Redirect "litarith_beq_pa_ble_toN.log" Print Assumptions ble_toN.
Redirect "litarith_beq_pa_bool_of_toN.log" Print Assumptions bool_of_toN.
