From LeanImport Require Import Lean.

(* Lean Transport Pair Cap on a Fin value pair (README, "Transport of proof arguments across Nat literals", "Lean
   Transport Pair Cap"): dumps/lean434/bits.ndjson, the library and axioms (lines 1 to 31131) and the definitions of
   cap_n (lines 33542 to 33554), then cap_n alone (line 33555: BitVec 41, 65535 + 3 against 65538) under Succeed at
   each cap so every cap sees the same state. In this file's order the Fin value pair needs 27,885 steps (counters of
   this file): at the cap 27884 it is declined (no transported line, the entry declared), at 27885 and 27886 it casts
   (1 argument, RLI434BT_cap_n__nat_eq_3), and the plain import at the default cap casts and declares the lemma.
   Each Pair Cap line carries #[warnings="-unknown-option"], as in tests/litarith_budget.v. Every entry takes at most
   0.32 s in the plain build (limit 10 s). tests/litarith_bits_cap.expect checks the logs. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 10.
Redirect "litarith_bits_cap_lib.log" Lean Import "../dumps/lean434/bits.ndjson" 1 31132.
Redirect "litarith_bits_cap_defs.log" Lean Import "../dumps/lean434/bits.ndjson" 33542 33555.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 27884.
Redirect "litarith_bits_cap_lo.log" Succeed Lean Import "../dumps/lean434/bits.ndjson" 33555 33556.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 27885.
Redirect "litarith_bits_cap_at.log" Succeed Lean Import "../dumps/lean434/bits.ndjson" 33555 33556.
#[warnings="-unknown-option"] Set Lean Transport Pair Cap 27886.
Redirect "litarith_bits_cap_hi.log" Succeed Lean Import "../dumps/lean434/bits.ndjson" 33555 33556.
#[warnings="-unknown-option"] Unset Lean Transport Pair Cap.
Redirect "litarith_bits_cap.log" Lean Import "../dumps/lean434/bits.ndjson" 33555 33556.

(* r5 error: The reference RLI434BT_cap_n__nat_eq_3 was not found *)
Check RLI434BT_cap_n__nat_eq_3.
