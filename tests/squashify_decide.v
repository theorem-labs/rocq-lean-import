From LeanImport Require Import Lean.

(* A type is squashed as Lean's own recursor says (README, "Subsingletons"): the export's recursor T.rec has a
   first motive over Sort u for a universe parameter u of its own when Lean lets T eliminate into any sort, and a
   motive over Prop when it lets T eliminate only into Prop. The importer reads that sort, computes Lean v4.34.0's
   rule (elim_only_at_universe_zero), and refuses a type on which the two differ, naming it.
   dumps/lean434/squash_rec.ndjson (src/RLI434SquashRec.lean, Lean v4.34.0, lean4export 076e8e57) holds four types in
   Sort u, a universe that can be 0, which Lean's kernel decides by the rule as it does a type in Prop:
   SortU (two constructors) and SortUNonProp (a field in Sort u that is no result argument) eliminate only into Prop;
   SortU0 (no constructor) and SortUProp (a field that is a proof) eliminate into any sort.
   The six other exports are edited exports of single types (README of dumps/lean434): the recursor of each of
   PlantedAny, PlantedSucc, PlantedProp and PlantedMotive disagrees with the rule or has a motive over a sort that
   Lean's kernel never makes, and NoRec and NoRecAny have no recursor at all. NoRecAny, planted in the export of
   PlantedProp, has one constructor whose one field has type NoRecAny, a field in Prop: Lean's rule lets it eliminate
   into any sort, and Rocq would squash it. tests/squashify_decide.expect checks the logs, among them the lines that
   record each decision. *)
Set Lean Error Mode "Fail".
(* The record of each decision (README, "Subsingletons"): the line of each type of squash.ndjson (see tests/squashify.v)
   and of Lean's own Acc, Eq, And, True and False, in the import's log. *)
Redirect "squashify_decide_lines.log" Lean Import "../dumps/lean434/squash.ndjson".
Redirect "squashify_decide_import.log" Lean Import "../dumps/lean434/squash_rec.ndjson".
Redirect "squashify_decide_schemes_SortU.log" Search RLI434Sq_SortU.
Redirect "squashify_decide_schemes_SortU0.log" Search RLI434Sq_SortU0.
Redirect "squashify_decide_schemes_SortUProp.log" Search RLI434Sq_SortUProp.
Redirect "squashify_decide_schemes_SortUNonProp.log" Search RLI434Sq_SortUNonProp.

(* A planted disagreement is refused, and only that type: in Skip mode the import goes on. *)
Set Lean Error Mode "Skip".
Redirect "squashify_decide_planted_any.log" Lean Import "../dumps/lean434/squash_rec_planted_any.ndjson".
(* The refused type is not declared, so its name is free. *)
(* r5 error: RLI434Sq_PlantedAny already exists. *)
Definition RLI434Sq_PlantedAny := Set.
Redirect "squashify_decide_planted_succ.log" Lean Import "../dumps/lean434/squash_rec_planted_succ.ndjson".
Redirect "squashify_decide_planted_prop.log" Lean Import "../dumps/lean434/squash_rec_planted_prop.ndjson".
Redirect "squashify_decide_planted_motive.log" Lean Import "../dumps/lean434/squash_rec_planted_motive.ndjson".

(* An export with no recursor of the type is decided by the rule alone: the type imports, squashed. *)
Redirect "squashify_decide_norec.log" Lean Import "../dumps/lean434/squash_rec_norec.ndjson".
Redirect "squashify_decide_schemes_NoRec.log" Search RLI434Sq_NoRec.

(* An export with no recursor of a type that the rule lets eliminate into any sort and that Rocq would squash: the
   type imports with Rocq's elimination check off, and both its schemes exist. *)
Redirect "squashify_decide_norec_any.log" Lean Import "../dumps/lean434/squash_rec_norec_any.ndjson".
Redirect "squashify_decide_schemes_NoRecAny.log" Search RLI434Sq_NoRecAny.
