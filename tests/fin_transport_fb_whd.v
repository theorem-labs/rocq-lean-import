From LeanImport Require Import Lean.

(* Row M2-budget-nv: the step budget runs out inside a head reduction that gives no value, and the pass stops there;
   it does not end the reduction with no value and go on. dumps/lean434/fb_whd.ndjson is exported from
   dumps/lean434/src/RLI434FbWhd.lean (its row in dumps/lean434/README.md): RLI434FW.whd_nv has the shape of
   RLI434B.bud_fb (tests/fin_transport_bitwise.v), and the Fin value of its right side is a head reduction of 66
   steps, past the cap of 64, each level of which substitutes a ballast of 1,000 nodes at two places. From the
   counters of this file at the default budget: the argument part's debit when the reduction starts is D = 12,305,
   the reduction's own debit F = 27,557, and the argument takes R = 8,472 steps after the reduction gives no value.
   At N = D + F / 2 = 26,084 the budget runs out inside the reduction and the pass stops; a pass that ended the
   reduction there with no value, giving the part back the steps it took, would take R <= N - D steps more and not
   stop. *)
Set Warnings "+unknown-option".
Set Lean Error Mode "Skip".
Set Lean Entry Timeout 20.
Redirect "fin_transport_fb_whd_deps.log" Lean Import "../dumps/lean434/fb_whd.ndjson" 1 9593.
Set Lean Transport Step Budget 26084.
Redirect "fin_transport_fb_whd.log" Lean Import "../dumps/lean434/fb_whd.ndjson" 9593.
Unset Lean Transport Step Budget.
