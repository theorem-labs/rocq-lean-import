From LeanImport Require Import Lean.

(* Row P-range-text (b) of the Rocq ids (README.md, "Rocq ids", item 9): the text export dumps/ids_text_order in two
   ranges, the first ending before RLINT.S's line (19). Lean Ids Pass between them starts the pass from the start
   state the import's pass uses, not from the first range's parser state, and finds RLINT.S.f, which is not in
   projection form: the second range keys RLINT.S's field by index. *)
Set Lean Error Mode "Skip".
Redirect "ids_range_text_1.log" Lean Import "../dumps/ids_text_order" 1 19.
Redirect "ids_range_text_pass.log" Lean Ids Pass "../dumps/ids_text_order".
Redirect "ids_range_text_2.log" Lean Import "../dumps/ids_text_order" 19.
Check RLINT_S__m0.
Check RLINT_S_f.
