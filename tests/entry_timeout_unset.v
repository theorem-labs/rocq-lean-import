From LeanImport Require Import Lean.

(* A separate compile keeps entry_timeout.v's successful import out of this
   state, so Unset must permit a fresh check rather than reuse its declaration. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Fail".
Set Lean Entry Timeout 1.
Unset Lean Entry Timeout.
Redirect "entry_timeout_unset.log" Timeout 300 Lean Import "../dumps/lean434/timeout.ndjson" 1 2196.
Check RLI434T_slow_sum.
