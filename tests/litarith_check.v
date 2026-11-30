From LeanImport Require Import Lean.

(* Lean Transport Check Charges (README): every proof builder of literal arithmetic and of the Nat certificates
   checks that the tree it built is no larger than the steps it charged (the drop of the step counter across
   it), and the import refuses the entry, naming the builder, when it is larger. dumps/lean434/litarith.ndjson, all its lines (1 to 27818: every fixture of the
   literal-arithmetic tests, the nested division nd_3 (27250) and the nested pair nest_pair (27290) of
   gcurl-table-g-p.md among them), imported with the option on: no entry is refused for a charge, and nd_3,
   nest_pair and div_assume cast as without it. With an under-charge planted (the mutant gp-div-sa:
   certify_div pays its dividend's certificate once though it places it twice) nd_3 is refused with
   certify_div named. The checks of one entry share one memo of tree sizes: pow_1024b (24558) imports within
   the 10 s Entry Timeout (without the memo its checks take about 29 s). Seven entries take 9 to 13 s with the option
   on or off (one pod, on / off): rounds_15 (24160) 10.9 / 11.5 s, rounds_16 (24173) 12.4 / 12.5 s, rounds_17
   (24190) 12.8 / 12.7 s, chain_rounds_15 (26545) 10.2 / 10.4 s, chain_rounds_16 (26553) 9.6 / 9.2 s, chain_rounds_17
   (26561) 11.6 / 11.0 s and wait_rounds_17 (26955) 9.9 / 10.3 s (gcurl-table-g-p.md §1.5): each is imported on its
   own at an Entry Timeout of 60 s, as tests/litarith_eval.v imports them, and the file's 10 s is restored
   right after it, so that their builders are checked in every run.
   With G-q rounds_16 and chain_rounds_15 take 0.45 / 0.36 s and 0.38 / 0.43 s on / off (their first place
   casts again); their imports stay at 60 s, as at G-p.
   G-q's block (27291 to 27685, gcurl-table-g-q.md), lit_qbig's eight literals of 1,024 bits and
   bud_total_s's 24 held decides among it, at an Entry Timeout of 60 s: every lit_cert certificate checked,
   lit_qbig's eight and bud_total_s's 24 cast.
   The diff reviews' block (27686 to 27787, tests/litarith_hold.v and tests/litarith_budget.v): mod_param_cls,
   mod_param_fn and cert_succ cast, cert_succ's certificate taking the step of a Nat_succ that is no literal
   (certify_steps, checked against its size: the mutant gp-cert-step, which counts that step's size as its
   sub-certificate's plus one, has cert_succ refused with certify_steps named), and chain_reset's pair casts at the
   default cap and its builders are checked (its decline at 200000 is tests/litarith_budget.v's row). The nest of
   tests/litarith_pair_cap.v (27788 to 27818): nest_two casts, its builders checked too.
   The file runs at the default cap of the pair (README, "Lean Transport Pair Cap"): the pairs that cast only
   above 200000 cast here, their builders checked (tidy_big, lbits_1023, lbits_1024, bud_total's 33, chain_8,
   chain_9, mod_rem0), and nest_capped's outer pair, which ends with nothing held at that cap, shares its cap with
   the pairs below it, the first of which is declined at what is left, so that its Nat place casts (README, "Lean
   Transport Pair Cap").
   The held decisions' fixtures, after every line of litarith.ndjson, each export whole: dumps/lean434/decision.ndjson
   (tests/litarith_decision.v), dumps/lean434/combine.ndjson (tests/litarith_combine.v) and
   dumps/lean434/data.ndjson (tests/litarith_data.v): the rows that cast there cast here, every builder of a held
   decision checked (decision_lemma, the HInst cast, the NonNeg casts, the lemma constants), and no entry is refused
   for a charge.
   tests/litarith_check.expect checks the logs. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Set Lean Transport Check Charges.
Redirect "litarith_check.log" Lean Import "../dumps/lean434/litarith.ndjson" 1 24160.
Set Lean Entry Timeout 60.
Redirect "litarith_check_rounds_15.log" Lean Import "../dumps/lean434/litarith.ndjson" 24160 24161.
Set Lean Entry Timeout 10.
Redirect "litarith_check_1.log" Lean Import "../dumps/lean434/litarith.ndjson" 24161 24173.
Set Lean Entry Timeout 60.
Redirect "litarith_check_rounds_16.log" Lean Import "../dumps/lean434/litarith.ndjson" 24173 24174.
Set Lean Entry Timeout 10.
Redirect "litarith_check_2.log" Lean Import "../dumps/lean434/litarith.ndjson" 24174 24190.
Set Lean Entry Timeout 60.
Redirect "litarith_check_rounds_17.log" Lean Import "../dumps/lean434/litarith.ndjson" 24190 24191.
Set Lean Entry Timeout 10.
Redirect "litarith_check_3.log" Lean Import "../dumps/lean434/litarith.ndjson" 24191 26545.
Set Lean Entry Timeout 60.
Redirect "litarith_check_chain_rounds_15.log" Lean Import "../dumps/lean434/litarith.ndjson" 26545 26546.
Set Lean Entry Timeout 10.
Redirect "litarith_check_4.log" Lean Import "../dumps/lean434/litarith.ndjson" 26546 26553.
Set Lean Entry Timeout 60.
Redirect "litarith_check_chain_rounds_16.log" Lean Import "../dumps/lean434/litarith.ndjson" 26553 26554.
Set Lean Entry Timeout 10.
Redirect "litarith_check_5.log" Lean Import "../dumps/lean434/litarith.ndjson" 26554 26561.
Set Lean Entry Timeout 60.
Redirect "litarith_check_chain_rounds_17.log" Lean Import "../dumps/lean434/litarith.ndjson" 26561 26562.
Set Lean Entry Timeout 10.
Redirect "litarith_check_6.log" Lean Import "../dumps/lean434/litarith.ndjson" 26562 26955.
Set Lean Entry Timeout 60.
Redirect "litarith_check_wait_rounds_17.log" Lean Import "../dumps/lean434/litarith.ndjson" 26955 26956.
Set Lean Entry Timeout 10.
Redirect "litarith_check_7.log" Lean Import "../dumps/lean434/litarith.ndjson" 26956 27291.
Set Lean Entry Timeout 60.
Redirect "litarith_check_q.log" Lean Import "../dumps/lean434/litarith.ndjson" 27291 27686.
Set Lean Entry Timeout 10.
Redirect "litarith_check_r.log" Lean Import "../dumps/lean434/litarith.ndjson" 27686 27819.
Redirect "litarith_check_decision.log" Lean Import "../dumps/lean434/decision.ndjson".
Redirect "litarith_check_combine.log" Lean Import "../dumps/lean434/combine.ndjson".
Redirect "litarith_check_data.log" Lean Import "../dumps/lean434/data.ndjson".
Unset Lean Transport Check Charges.
