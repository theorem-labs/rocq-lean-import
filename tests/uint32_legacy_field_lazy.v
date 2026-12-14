(* Check (B) and lazy instantiation for UInt32 and Char on the legacy path, in a session that registers only the
   pre-4.17 records of both (twin of tests/uint32_legacy_field.v under Lean Lazy Instantiation). After importing
   dumps/lean434/uint32_legacy_char.ndjson lazily, neither UInt32 nor Char is declared yet.
   1. Forcing Char.val alone (lines 26-29 of dumps/lean434/uint32_legacy_fields.ndjson, under Succeed) instantiates
      Char before UInt32: Char still binds to lean.Char.legacy from UInt32's saved entry.
   2. Importing dumps/lean434/uint32_legacy_fields.ndjson lazily saves both UInt32.val and Char.val without a Check (B)
      conflict; importing it again skips both as duplicates. *)
Declare ML Module "coq-lean-import.plugin".

Set Universe Polymorphism.
Set Primitive Projections.

Inductive Fin@{} : Set := Fin_mk.
Register Fin as lean.Fin.

Record UInt32_legacy@{} : Set := UInt32_legacy_mk { val0 : Fin }.
Register UInt32_legacy as lean.UInt32.legacy.

Record Char_legacy@{} : Set := Char_legacy_mk { val1_legacy : UInt32_legacy }.
Register Char_legacy as lean.Char.legacy.

Set Lean Error Mode "Skip".
Set Lean Lazy Instantiation.
Redirect "uint32_legacy_field_lazy_a.log" Lean Import "../dumps/lean434/uint32_legacy_char.ndjson".
Unset Lean Lazy Instantiation.
Redirect "uint32_legacy_field_lazy_force_char.log" Succeed Lean Import "../dumps/lean434/uint32_legacy_fields.ndjson" 26.
Set Lean Lazy Instantiation.
(* r5 assertion: "uint32_legacy_field_lazy.log" the entry Char.val of Test.uint32_legacy_field_lazy is not in projection form *)
Redirect "uint32_legacy_field_lazy.log" Lean Import "../dumps/lean434/uint32_legacy_fields.ndjson".
Redirect "uint32_legacy_field_lazy_again.log" Lean Import "../dumps/lean434/uint32_legacy_fields.ndjson".
Unset Lean Lazy Instantiation.
