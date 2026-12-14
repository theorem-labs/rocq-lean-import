From LeanImport Require Import Lean.

(* Row X-text-require of the Rocq ids (README.md, "Rocq ids", item 9): a text range continued after the load of a
   library that imported another text export continues the earlier range of its own file, as
   tests/parse_text_recovery_prefix.v without the load. *)
Set Lean Error Mode "Skip".
Redirect "ids_text_require_first.log" Lean Import "../dumps/parse_text_recovery" 1 12.
From Test Require ids_order_saved_t.
Redirect "ids_text_require.log" Lean Import "../dumps/parse_text_recovery" 12 16.
Check RLITextAfter.
Fail Check RLITextRefused.
