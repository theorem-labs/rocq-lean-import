(* Check (B) for a field of UInt32 or Char on the legacy path, in a session that registers only the pre-4.17
   records of both: this file loads the importer without src/Lean.v, and registers lean.Fin, lean.UInt32.legacy and
   lean.Char.legacy (not lean.UInt32, not lean.Char). dumps/lean434/uint32_legacy_char.ndjson (Lean 4.16.9) binds
   UInt32, whose field is a Fin, to UInt32_legacy, and Char, whose field is a UInt32, to Char_legacy, since UInt32
   is bound to lean.UInt32.legacy; the field of each is keyed by name. dumps/lean434/uint32_legacy_fields.ndjson then
   brings def UInt32.val (line 25) and def Char.val (line 29), neither in projection form. UInt32 and Char are
   predeclared at instance 0, as the import bound them, so check (B) does not apply: each entry is declared under its
   own id, as Fin.val is in tests/ids_order_fin.v. tests/uint32_legacy_field.expect checks the logs. *)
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
Redirect "uint32_legacy_field_a.log" Lean Import "../dumps/lean434/uint32_legacy_char.ndjson".
(* Before its fix (ci/build-9.2-cut.sh --revert-fix), check (B) refuses both entries, UInt32 and Char being read
   as not predeclared: tests/uint32_legacy_field.expect refuses the first refusal after the compile, and the log
   holds the second. *)
(* r5 assertion: "uint32_legacy_field.log" the entry UInt32.val of Test.uint32_legacy_field is not in projection form *)
(* r5 log: "uint32_legacy_field.log" the entry Char.val of Test.uint32_legacy_field is not in projection form, and the keys of Char from Test.uint32_legacy_field key its field 0 by name *)
Redirect "uint32_legacy_field.log" Lean Import "../dumps/lean434/uint32_legacy_fields.ndjson".
Redirect "uint32_legacy_field_map.log" Lean Print Ids.
