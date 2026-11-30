From LeanImport Require Import Lean.

(* A generated lemma whose check by the kernel overflows the stack (gbv-table.md, row BV-overflow; condition (e)):
   dumps/lean434/u8.ndjson's le16_65535 (export line 9243, tests/fin_transport_ceiling.v), whose Fin lemma
   RLI434U8_le16_65535__nat_eq_1 goes through the unary literal 65535. At the suite's stack (131072 KiB) the kernel
   checks it in about 2 s and the entry casts; at 8192 and 16384 KiB its check overflows the stack within the entry's
   first 0.02 s. The importer then logs "the generated lemma RLI434U8_le16_65535__nat_eq_1 is refused by the kernel:
   its check overflows the stack", the argument keeps Lean's term, which the kernel accepts, and the entry imports;
   before the fix the overflow ended the entry ("Skipping: Error at line 9243", "Stack overflow."). The lines
   tests/bvfin_overflow.expect checks hold at both stacks. ci/build-9.2-cut.sh --revert-fix runs both sides at
   8192 KiB (the stack column of this test's row in tests/lean434_features.txt): the parent of the fix fails at
   le16_65535. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 20.
Redirect "bvfin_overflow.log" Lean Import "../dumps/lean434/u8.ndjson" 1 9244.
Check RLI434U8_le16_65535.
