(* Loaded by tests/litarith_pair_cap.v (Fail Load, its row of a value above max_int) and never compiled: it is not
   in tests/_CoqProject. Rocq's numeral reader refuses the decimal 2^62 before the option sees it, a parse error
   that Fail on the same line would not catch. *)
Set Lean Transport Pair Cap 4611686018427387904.
