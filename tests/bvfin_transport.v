From LeanImport Require Import Lean.

(* The Fin case at a BitVec place (README, "Transport of proof arguments across Nat literals", the Fin case; the
   table gbv-table.md): dumps/lean434/bvfin.ndjson, the export of dumps/lean434/src/RLI434BvFin.lean. Each theorem
   passes a proof `h` whose type holds `BitVec.ofNat w k % BitVec.ofNat w 32` where the expected type holds
   `BitVec.ofNat w k` (the pair of Lean v4.34.0's nine Init.Data.String.Decode theorems at w = 32, k = 6, 12, 18).
   The `%` side's Fin value is `BitVec.toNat w (BitVec.ofNat w k) % BitVec.toNat w (BitVec.ofNat w 32)`, whose divisor
   the Fin case now reads through `BitVec.toNat` (below 65536), so the pair is a Fin hole: its lemma is the two Fin
   values' equality at Nat (through the unary literal of the value), and the cast is `sprop_transport` (a relevant
   argument: `rel_transport`) with the motive that rebuilds `BitVec.ofFin` over `Fin.mk`. Without the cast, Rocq's
   kernel converts the two sides at once at width 12 and far longer than this file's limit from width 16; literal
   arithmetic's lemma at `BitVec w` (the source before this change) has a check that overflows the stack at width
   32. The rows that get no Fin hole (a divisor 0, a value or an operand of 65536 or more, a pair of different values,
   an open side, a divisor whose reduction stops at an axiom) are left as before: literal arithmetic, or the kernel.
   The rows at the Fin case's ceiling, dd16_65536 and dd16_65537 (a dividend of 65536 or more at width 16), lit65535
   and lit65536 (a divisor or a dividend of 65536 or more at width 32), are imported at 20 s, their skip asserted:
   the kernel outlasts that limit on Lean's term, and a read past the ceiling would cast them within it (mutants
   gbv-noceil, gbv-ceil-le: gbv-table.md); at a stack of 64 MiB or less the kernel's check of lit65535's and
   lit65536's term overflows it in 24 to 41 s. dz32 (the divisor 0 at width 32) is imported at 5 s, its skip
   asserted; ovf_dz_w24 (the divisor 0 at width 24, imported without a cast in 31 to 52 s, tests/bvfin_overflow.v)
   is not imported. tests/bvfin_transport.expect checks the logs. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 20.
Redirect "bvfin_transport.log" Lean Import "../dumps/lean434/bvfin.ndjson" 1 21285.
Redirect "bvfin_transport_ceil16.log" Lean Import "../dumps/lean434/bvfin.ndjson" 21285 21324.
Redirect "bvfin_transport_lit.log" Lean Import "../dumps/lean434/bvfin.ndjson" 21324 21378.
Redirect "bvfin_transport_ceil32.log" Lean Import "../dumps/lean434/bvfin.ndjson" 21378 21407.
Redirect "bvfin_transport_dz8.log" Lean Import "../dumps/lean434/bvfin.ndjson" 21407 21408.
Set Lean Entry Timeout 5.
Redirect "bvfin_transport_dz32.log" Lean Import "../dumps/lean434/bvfin.ndjson" 21408 21419.
Set Lean Entry Timeout 20.
Redirect "bvfin_transport_rel.log" Lean Import "../dumps/lean434/bvfin.ndjson" 21419 21728.
Redirect "bvfin_transport_dz.log" Lean Import "../dumps/lean434/bvfin.ndjson" 21771 21912.
Redirect "bvfin_transport_bare.log" Lean Import "../dumps/lean434/bvfin.ndjson" 21913.

(* The congruence through BitVec.ofFin and Fin.mk is src/Lean.v's sprop_transport at every width (rel_transport at a
   relevant argument): what each relies on, and what a generated lemma relies on. *)
Redirect "bvfin_transport_pa_sprop.log" Print Assumptions sprop_transport.
Redirect "bvfin_transport_pa_rel.log" Print Assumptions rel_transport.
Redirect "bvfin_transport_pa_lemma.log" Print Assumptions RLI434BV_sh_w32_k6__nat_eq_1.
Redirect "bvfin_transport_print.log" Print RLI434BV_sh_w32_k6.
Check RLI434BV_sh_w32_k6.
Check RLI434BV_sh_w32_k12.
Check RLI434BV_sh_w32_k18.
Check RLI434BV_rel32.
