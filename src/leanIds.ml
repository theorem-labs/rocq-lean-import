open LeanExpr
module N = LeanName

(* README, "Rocq ids", item 6. *)

(* The shape of a definition's Lean value: lambdas around the projection of a field applied to the last binder
   ([Shape]), with that binder's type and the definition's universe parameters; [NotProj] for any other value. *)
type proj_shape = NotProj | Shape of { lams : int; ind : N.t; field : int; last_ty : expr; univs : N.t list }

(* The shape of the value [body] of a definition of universe parameters [univs]. *)
let shape_of univs body =
  let rec go k last = function
    | Lam (_, _, ty, b) -> go (k + 1) (Some ty) b
    | Proj (ind, field, Bound 0) -> (
      match last with Some last_ty -> Shape { lams = k; ind; field; last_ty; univs } | None -> NotProj)
    | _ -> NotProj
  in
  go 0 None body

(* Whether a definition of this shape is the projection function of field [m] of [s], an inductive type with [np]
   parameters and [nunivs] universe parameters: np + 1 lambdas whose last binder's type is [s] at the definition's
   own universe parameters in order (as many as [s] has), applied to the np bound parameters in order, around the
   projection of field [m] of [s] applied to that binder. *)
let shape_is_projection shape ~s ~np ~nunivs ~m =
  match shape with
  | NotProj -> false
  | Shape { lams; ind; field; last_ty; univs } ->
    let rec spine args = function App (f, a) -> spine (a :: args) f | e -> (e, args) in
    lams = np + 1 && N.equal ind s && field = m
    &&
    match spine [] last_ty with
    | Const (s', us), args ->
      N.equal s' s
      && List.length univs = nunivs
      && List.length us = nunivs
      && List.for_all2 (fun u v -> match u with U.UNamed u -> N.equal u v | _ -> false) us univs
      && List.length args = np
      && List.for_all2 (fun k a -> match a with Bound j -> j = np - 1 - k | _ -> false) (List.init np Fun.id) args
    | _ -> false

let is_projection_of (ind : ind) m = function
  | Def { univs; body; _ } ->
    shape_is_projection (shape_of univs body) ~s:ind.name ~np:(List.length ind.params)
      ~nunivs:(List.length ind.univs) ~m
  | Ax _ | Ind _ | Quot _ -> false

(* README, "Rocq ids", item 5. *)

(* The binder names of the fields of a constructor of this type (its parameters popped), in order. *)
let ctor_fields ty =
  let rec go acc = function Pi (_, f, _, b) -> go (f :: acc) b | _ -> List.rev acc in
  go [] ty

let record_fields (ind : ind) =
  match (ind.ctors, ind.ty) with [ (_, ty) ], Sort _ -> Some (ctor_fields ty) | _ -> None

type key = ByName of N.t | ByIndex

let decide_keys (ind : ind) fields ~nonproj =
  let others = List.map fst ind.ctors @ List.map fst ind.recs in
  Array.of_list
    (List.mapi
       (fun m f ->
         match (f : N.t :> N.comp list) with
         | [ N.Str _ ] ->
           let sf = N.concat ind.name f in
           if
             List.length (List.filter (N.equal f) fields) > 1
             || List.exists (N.equal sf) others
             || nonproj sf m
           then ByIndex
           else ByName sf
         | _ -> ByIndex)
       fields)

(* README, "Rocq ids", item 9: what the parse-only pass keeps. *)

type pass_entry = PDef of int * proj_shape | PAx of int | PInd of ind | PQuot

let pass_entry_of = function
  | Def { univs; body; _ } -> PDef (List.length univs, shape_of univs body)
  | Ax { univs; _ } -> PAx (List.length univs)
  | Ind ind -> PInd ind
  | Quot _ -> PQuot

let pass_by_name entries =
  List.fold_left (fun m (n, e) -> if N.Map.mem n m then m else N.Map.add n e m) N.Map.empty entries

let nonproj_of by_name =
  N.Map.fold
    (fun _ e acc ->
      match e with
      | PInd ind -> (
        match record_fields ind with
        | None -> acc
        | Some fields ->
          let not_projection sf m =
            match N.Map.find_opt sf by_name with
            | Some (PDef (_, shape)) ->
              not
                (shape_is_projection shape ~s:ind.name ~np:(List.length ind.params)
                   ~nunivs:(List.length ind.univs) ~m)
            | Some (PAx _ | PInd _ | PQuot) -> true
            | None -> false
          in
          let acc = ref acc in
          Array.iteri
            (fun m -> function ByName sf when not_projection sf m -> acc := N.Set.add sf !acc | ByName _ | ByIndex -> ())
            (decide_keys ind fields ~nonproj:(fun _ _ -> false));
          !acc)
      | PDef _ | PAx _ | PQuot -> acc)
    by_name N.Set.empty

(* [Lean Check Ids]. *)

let rocq_label_suffixes = N.eliminator_words @ List.map (fun w -> w ^ "_nodep") N.eliminator_words

type obj_key =
  | KEntry of N.t * int
  | KLemma of N.t * [ `Nat | `Rel ] * int
  | KCtor of N.t * int
  | KScheme of N.t * int
  | KField of N.t * int * int

let pr_obj_key = function
  | KEntry (n, i) -> Pp.(str "the entry " ++ N.pp n ++ str " at instance " ++ int i)
  | KLemma (n, pass, k) ->
    Pp.(str "lemma " ++ int k ++ str " of the " ++ str (match pass with `Nat -> "SProp" | `Rel -> "relevant")
        ++ str " pass of " ++ N.pp n)
  | KCtor (n, i) -> Pp.(str "the constructor " ++ N.pp n ++ str " at instance " ++ int i)
  | KScheme (n, j) -> Pp.(str "the scheme of " ++ N.pp n ++ str " at instance " ++ int j)
  | KField (s, m, i) -> Pp.(str "the projection of field " ++ int m ++ str " of " ++ N.pp s ++ str " at instance " ++ int i)

(* [Lean Check Ids Vectors]. *)

let check_vectors f =
  let fail lnum why = CErrors.user_err Pp.(str "line " ++ int lnum ++ str " of " ++ str f ++ str ": " ++ why) in
  let number lnum what s =
    match LeanParseShared.decimal s with Some v -> v | None -> fail lnum Pp.(str "bad " ++ str what ++ str " " ++ str s)
  in
  let name lnum s =
    let comp n = function
      | `String c -> (try N.append n c with N.Malformed_utf8 -> fail lnum Pp.(str "a component is not UTF-8"))
      | `Int v when v >= 0 -> N.append_num n v
      | _ -> fail lnum Pp.(str "bad name " ++ str s)
    in
    match Yojson.Safe.from_string s with
    | `List (_ :: _ as cs) -> List.fold_left comp N.anon cs
    | _ -> fail lnum Pp.(str "bad name " ++ str s)
    | exception Yojson.Json_error e -> fail lnum Pp.(str "bad name " ++ str s ++ str ": " ++ str e)
  in
  let tagged lnum tg =
    match String.index_opt tg ':' with
    | Some k -> (String.sub tg 0 k, number lnum "tag" (String.sub tg (k + 1) (String.length tg - k - 1)))
    | None -> fail lnum Pp.(str "bad tag " ++ str tg)
  in
  (* Whether the line's id is a Rocq identifier that no object has as its id (it decodes to nothing). An identifier
     Rocq refuses is left to the comparison, which it fails. *)
  let no_object id =
    match Names.Id.of_string id with
    | exception e when CErrors.noncritical e -> false
    | id -> Option.is_empty (N.of_rocq_id id)
  in
  let rec go ch lnum =
    match input_line ch with
    | exception End_of_file -> lnum - 1
    | l ->
      (match String.split_on_char '\t' l with
      | [ n; i; tg; id ] ->
        let n = name lnum n and i = number lnum "instance" i in
        let got =
          match tg with
          | "-" -> N.rocq_id n i
          | _ -> (
            match tagged lnum tg with
            | "field", m -> N.field_id n m i
            | "nat", k -> N.lemma_id (N.rocq_id n i) `Nat k
            | "rel", k -> N.lemma_id (N.rocq_id n i) `Rel k
            | _ -> fail lnum Pp.(str "bad tag " ++ str tg))
        in
        if no_object id then fail lnum Pp.(str "the id " ++ str id ++ str " decodes to no object");
        if not (String.equal (Names.Id.to_string got) id) then
          fail lnum Pp.(str "the vector gives " ++ str id ++ str ", the importer " ++ Names.Id.print got)
      | _ -> fail lnum Pp.(str "not four fields separated by tabs"));
      go ch (lnum + 1)
  in
  let lines =
    match open_in f with
    | exception Sys_error e -> CErrors.user_err Pp.(str "Lean Check Ids Vectors: " ++ str e)
    | ch -> LeanParseShared.with_channel ch (fun ch -> go ch 1)
  in
  Feedback.msg_info Pp.(str "vectors: " ++ int lines ++ str " lines")
