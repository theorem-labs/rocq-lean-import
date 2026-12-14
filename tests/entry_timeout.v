From LeanImport Require Import Lean.

(* An importer that does not know the option Lean Entry Timeout fails at the
   Set below, instead of only warning and importing with no limit. *)
Set Warnings "+unknown-option".
Set Lean Entry Timeout 1.

(* T6, T11: the limit must be a positive number of seconds: 0 and -1 are
   refused. *)
Redirect "entry_timeout_zero.log" Fail Set Lean Entry Timeout 0.
Redirect "entry_timeout_negative.log" Fail Set Lean Entry Timeout -1.

(* T15, T2: the largest value tested, 2^30 s, is accepted, and a small entry
   imports under it. *)
Set Lean Entry Timeout 1073741824.
Redirect "entry_timeout_large.log" Succeed Lean Import "../dumps/lean434/timeout.ndjson" 1 132.

(* T1, T9: Fail rolls back the first attempt, so the successful run checks the
   same proof fresh. Its shorter line limit must not time the declaration. *)
Set Lean Entry Timeout 1.
Set Lean Error Mode "Fail".
Redirect "entry_timeout_retry.log" Fail Timeout 20 Lean Import "../dumps/lean434/timeout.ndjson" 1 2196.
Fail Check RLI434T_slow_sum.
Set Lean Entry Timeout 300.
Set Lean Line Timeout 1.
Redirect "entry_timeout_retry_ok.log" Timeout 320 Lean Import "../dumps/lean434/timeout.ndjson" 1 2196.
Check RLI434T_slow_sum.
Unset Lean Line Timeout.

(* T8: an outer Timeout shorter than the entry limit fires first: the command
   ends in Timeout!, and no entry is refused for the entry limit. *)
Set Lean Entry Timeout 10.
Set Lean Error Mode "Skip".
Redirect "entry_timeout_outer.log" Fail Timeout 5 Lean Import "../dumps/lean434/timeout_cases.ndjson".

(* T4: in Stop mode the import ends at the entry that runs out of time, and
   succeeds; the entries after it are not read. *)
Set Lean Entry Timeout 1.
Set Lean Error Mode "Stop".
Redirect "entry_timeout_stop.log" Succeed Timeout 20 Lean Import "../dumps/lean434/timeout_cases.ndjson".

(* T5: in Fail mode the refusal of that entry is the error of the command. *)
Set Lean Error Mode "Fail".
Redirect "entry_timeout_fail.log" Fail Timeout 20 Lean Import "../dumps/lean434/timeout_cases.ndjson".

(* T3, T7, T16: in Skip mode the entry that runs out of time and the entry
   that uses it are refused, and the import goes on. *)
Set Lean Error Mode "Skip".
Set Lean Line Timeout 5.
Redirect "entry_timeout_skip.log" Timeout 20 Lean Import "../dumps/lean434/timeout_cases.ndjson".
Check RLI434T_fast.
Fail Check RLI434T_slower_sum.
Check RLI434T_after_slow.
Fail Check RLI434T_needs_slower.

(* The limit also bounds the kernel's check of an inductive type: a field of
   RLI434T.SlowBox's constructor has a type that applies a function to the
   decide proof of slow_sum, and checking that application takes more than
   1 s. The entry is refused when its limit runs out there, and the type is not
   declared again without a limit. *)
Set Lean Error Mode "Fail".
Redirect "entry_timeout_inductive.log" Fail Timeout 120 Lean Import "../dumps/lean434/timeout_inductive.ndjson".
