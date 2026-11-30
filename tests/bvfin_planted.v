From LeanImport Require Import Lean.

(* The kernel refusing the Fin lemma of a BitVec pair, and the cast (gbv-table.md, rows BV-plant-lemma and
   BV-plant-cong): dumps/lean434/bvfin_planted.ndjson is bvfin.ndjson with the library's `Nat.mod` renamed
   `Nat.modLib` and the fixtures' `RLI434BV.pmod` named `Nat.mod`, whose value is `Nat.add` (the README's rule). The
   pass reads the planted `Nat.mod` by its name, as Lean's `%`; the kernel computes `Nat.add`.
   - plant_div: `BitVec.ofNat 32 6 % BitVec.ofNat 32 (pmod 33 32)` against `BitVec.ofNat 32 0`: the pass reads the
     divisor through `BitVec.toNat` as 33 % 32 = 1 and the value 6 % 1 = 0, the kernel computes the divisor as 65
     and 6 % 65 = 6: the Fin lemma is refused (its line), the argument keeps Lean's term, which the kernel refuses
     too (6 against 0): the entry is skipped with Lean's error.
   - plant_cong: sh_w32_k6's pair, cast, beside `pmod 7 3` against 1, which the pass leaves to the kernel (equal
     values below 4096); the kernel computes 10: the transported value is refused, then Lean's value: skipped.
   - after: imports. tests/bvfin_planted.expect checks the log. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 20.
Redirect "bvfin_planted.log" Lean Import "../dumps/lean434/bvfin_planted.ndjson" 1 20465.
Redirect "bvfin_planted_rows.log" Lean Import "../dumps/lean434/bvfin_planted.ndjson" 21731 21771.
Fail Check RLI434BV_plant_div.
Fail Check RLI434BV_plant_cong.
Check RLI434BV_after.
