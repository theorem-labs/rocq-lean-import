From LeanImport Require Import Lean.

(* Lean's _private.Init.Data.String.Decode.0.Char.toNat_le._proof_1_1, the last entry of
   dumps/lean434/tonat_le.ndjson, which is exported from that theorem alone. The importer appends a numeric name
   component to the one before it, so the log names it _private.Init.Data.String.Decode0.Char.toNat_le._proof_1_1.
   When the stack fix was made, the import of this entry ended in Stack overflow. at a soft stack of 8, 16, 32 and
   64 MiB, and completed at 128 MiB. With the transport pass at its default budget, the import now completes at
   8 MiB as well. So this file imports every entry before it at the defaults, then imports this entry on its own
   at a step budget of 1, and then restores the default budget. At that budget the pass stops at its first step,
   and the kernel checks Lean's own value in full, as it does when the pass changes nothing.
   ci/build-9.2-cut.sh --revert-fix runs this file with the head's src/ on both sides. At the soft stack of its
   CUT_STACK_KIB line (131072 KiB) the file must pass. At the default soft stack (8 MiB on Linux unless raised),
   which the parent of the stack fix keeps, the import of this entry must fail as the r5 lines say: its log has the
   pass's stop line, and the Rocq error of that import names this entry and holds Stack overflow. A timeout, a
   killed run, a refusal for another reason, an error at another command or a pass on that side does not meet
   them. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Fail".
Redirect "lean434_stack_deps.log" Lean Import "../dumps/lean434/tonat_le.ndjson" 1 75794.
Set Lean Transport Step Budget 1.
(* r5 log: "lean434_stack.log" line 75794: _private.Init.Data.String.Decode0.Char.toNat_le._proof_1_1: the transport pass stops: it needs more than 1 steps or a nesting deeper than 10000; the value is left as Lean's *)
(* r5 error: Stack overflow. *)
Redirect "lean434_stack.log" Lean Import "../dumps/lean434/tonat_le.ndjson" 75794 75795.
Unset Lean Transport Step Budget.

Check _private_Init_Data_String_Decode0_Char_toNat_le__proof_1_1__s8ls4s4s6s6n1s4s8ls10lll.
