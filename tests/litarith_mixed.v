From LeanImport Require Import Lean.

(* Same-constructor equality refutation at closed parameterless data types (README, "Transport of proof arguments
   across Nat literals"): one_arg_proj requires no parameters or indices and every constructor taking a single
   relevant Nat argument. In Mixed (a : Nat, b : Bool), the unsupported refutation is declined without emitting a
   refused lemma, so an independent subtraction in the same argument still casts; AllNat (three Nat-argument
   constructors) still casts, and different-constructor / equal-value cases on Mixed are unchanged. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 20.
Set Lean Transport Check Charges.
Redirect "litarith_mixed_check.log" Succeed Lean Import "../dumps/lean434/mixed.ndjson".
Unset Lean Transport Check Charges.
(* r5 assertion: "litarith_mixed.log" line 2846: RLI434Mixed.mixed_control: the generated lemma *)
(* r5 log lacks: "litarith_mixed.log" line 2846: RLI434Mixed.mixed_control: 1 argument(s) transported (RLI434Mixed_mixed_control__nat_eq_4) *)
Redirect "litarith_mixed.log" Lean Import "../dumps/lean434/mixed.ndjson".

Check RLI434Mixed_mixed_if.
Check RLI434Mixed_mixed_control.
Check RLI434Mixed_mixed_decide.
Check RLI434Mixed_mixed_decide_control.
Check RLI434Mixed_mixed_diff_ctor.
Check RLI434Mixed_mixed_eq_true.
Check RLI434Mixed_allnat_if.
Check RLI434Mixed_allnat_decide.
Check RLI434Mixed_idx_if.
