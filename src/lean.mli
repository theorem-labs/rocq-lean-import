(************************************************************************)
(*         *   The Coq Proof Assistant / The Coq Development Team       *)
(*  v      *   INRIA, CNRS and contributors - Copyright 1999-2019       *)
(* <O___,, *       (see CREDITS file for the list of authors)           *)
(*   \VV/  **************************************************************)
(*    //   *    This file is distributed under the terms of the         *)
(*         *     GNU Lesser General Public License Version 2.1          *)
(*         *     (see LICENSE file for the text of the license)         *)
(************************************************************************)

val import : from:int option -> until:int option -> string -> unit
(** [from] is inclusive (lines start at 1), [until] is exclusive *)

(** The commands of README, "Rocq ids". *)

val check_ids : string -> unit
(** [Lean Check Ids "<export>"] *)

val check_vectors : string -> unit
(** [Lean Check Ids Vectors "<file>"]: [LeanIds.check_vectors] with the importer's bindings ([vector_binding]). *)

val print_bindings : string option -> unit
(** [Lean Print Bindings] and [Lean Print Bindings "<file>"] *)

val check_bindings : string -> string list -> unit
(** [Lean Check Bindings "<file>" "<vector file>" ...] *)

val print_ids : string option -> unit
(** [Lean Print Ids] and [Lean Print Ids "<file>"] *)

val print_ids_pass : string -> unit
(** [Lean Ids Pass "<export>"] *)
