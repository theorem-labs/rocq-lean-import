From LeanImport Require Import Lean.

(* The low limit refuses the long Nat.Linear reflection proof before String.length.
   At the reading's larger limit the same entry imports; this probe checks the
   timeout and continued import, not an unfixed feature. *)
Set Lean Error Mode "Skip".
Set Warnings "+unknown-option".
Set Lean Entry Timeout 5.
Redirect "entry_timeout_string_length.log" Lean Import "../dumps/lean434/strings.ndjson".
