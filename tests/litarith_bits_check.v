From LeanImport Require Import Lean.

(* Lean Transport Check Charges (README, "Lean Transport Check Charges") over every builder of held Nat.shiftLeft,
   held Nat.lor, the Fin value path and the structural bound rule: the same ranges and limits of
   dumps/lean434/bits.ndjson as tests/litarith_bits.v, with Set Lean Transport Check Charges on. Every cast row casts
   as without the option and no entry is refused for a charge. In the plain build with the option on, every
   non-skipped row of the 5 s section takes at most 0.8 s and every row of the 60 s section at most 12.6 s
   (cmp_bits_op 12.6 s, fv_b_65535 9.1 s; or_b_65536_65536 5.6 s, or_b_65535_65535 4.5 s).
   tests/litarith_bits_check.expect checks the logs. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Set Lean Transport Check Charges.
Redirect "litarith_bits_check_lib.log" Lean Import "../dumps/lean434/bits.ndjson" 1 31154.
Set Lean Entry Timeout 5.
Redirect "litarith_bits_check.log" Lean Import "../dumps/lean434/bits.ndjson" 31154 33094.
Set Lean Entry Timeout 60.
Redirect "litarith_bits_check_slow.log" Lean Import "../dumps/lean434/bits.ndjson" 33094 33532.

(* r5 error: The reference RLI434BT_or_b_65536_0__nat_eq_2 was not found *)
Check RLI434BT_or_b_65536_0__nat_eq_2.
