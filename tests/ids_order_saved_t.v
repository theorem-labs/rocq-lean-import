From LeanImport Require Import Lean.

(* A library of row X-text-require of the Rocq ids (README.md, "Rocq ids", item 9): it imports the text export
   dumps/ids_text_order, whose parser state it keeps under that file's digest. *)
Set Lean Error Mode "Skip".
Redirect "ids_order_saved_t.log" Lean Import "../dumps/ids_text_order".
