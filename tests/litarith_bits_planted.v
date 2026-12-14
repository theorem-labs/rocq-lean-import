From LeanImport Require Import Lean.

(* Soundness of held Nat.shiftLeft, held Nat.lor and the Fin value path against wrong definitions and different
   values (README, "Transport of proof arguments across Nat literals"): dumps/lean434/bits_planted.ndjson, derived
   from dumps/lean434/src/RLI434BitsPl.lean (see dumps/lean434/README.md).
   - Planted library operations: Nat.shiftLeft (31156), Nat.lor (31162), Nat.beq (31166) and Nat.ble (31170) hold
     wrong values (cfirst, cfirst, cfalse, ctrue). planted_shl (31190) has its generated lemma refused by the kernel
     and is skipped; planted_or (31207) gets no lemma and is skipped. The kernel refuses the generated
     comparisons for planted_beq (31222) and planted_ble (31231), but both original entries import without a cast.
   - Fin value path: fv_ok (31253), two BitVec 32 of the same value 65537, casts (RLI434BP_fv_ok__nat_eq_3); fv_diff
     (31272), two BitVec 32 of different values (65537 against 65538, fv_diff_d replaced by fv_diff_w), gets no lemma
     and is skipped by the kernel's type error (10.5 s in the plain build, so this file runs at an Entry Timeout of
     60 s; every other entry takes under 0.1 s).
   tests/litarith_bits_planted.expect checks the log. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 60.
Redirect "litarith_bits_planted.log" Lean Import "../dumps/lean434/bits_planted.ndjson".

(* r5 error: The reference RLI434BP_fv_ok__nat_eq_3 was not found *)
Check RLI434BP_fv_ok__nat_eq_3.
