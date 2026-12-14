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
  let others = List.map fst ind.ctors @ List.map (fun r -> r.rec_name) ind.recs in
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

(* README, "Rocq ids", item 9: whether S is a record at instance 0, check (B)'s test. *)

(* Whether [ind] occurs in the type [e] of a field of its constructor, [j] binders inside that constructor's type
   (its parameters popped): [LeanParseShared.fix_ctor] has made [ind] the bound variable [j] there; a projection
   still names it. *)
let rec mentions (ind : ind) j = function
  | Bound k -> k = j
  | Const (c, _) -> N.equal c ind.name
  | Proj (s, _, e) -> N.equal s ind.name || mentions ind j e
  | App (a, b) -> mentions ind j a || mentions ind j b
  | Lam (_, _, a, b) | Pi (_, _, a, b) -> mentions ind j a || mentions ind (j + 1) b
  | Let { ty; v; rest; _ } -> mentions ind j ty || mentions ind j v || mentions ind (j + 1) rest
  | Sort _ | Nat _ | String _ -> false

(* Whether the Lean level [l] is Prop at instance 0, where no universe parameter is (the import declares a Lean Prop
   in SProp): [imax a b] is Prop when [b] is. *)
let rec level_is_prop = function
  | U.Prop -> true
  | U.Succ _ | U.UNamed _ -> false
  | U.Max (a, b) -> level_is_prop a && level_is_prop b
  | U.IMax (_, b) -> level_is_prop b

(* [l] with each universe parameter of [sub] replaced by its level. *)
let rec subst_level sub = function
  | U.UNamed v as l -> (match List.find_opt (fun (w, _) -> N.equal w v) sub with Some (_, u) -> u | None -> l)
  | U.Succ l -> U.Succ (subst_level sub l)
  | U.Max (a, b) -> U.Max (subst_level sub a, subst_level sub b)
  | U.IMax (a, b) -> U.IMax (subst_level sub a, subst_level sub b)
  | U.Prop -> U.Prop

(* Whether the Lean type [t] is a proposition at instance 0, read from its head: a Sort is none, a Pi is one when
   its codomain is, and a bound variable or a constant applied to n arguments is one when its type, past n Pis, is
   [Sort l] with [l] Prop. [None] when the head says nothing (a type that unfolds to a Sort, a lambda, a let, a
   projection, a constant [type_of] does not know). [ctx]: the types of the bound variables, innermost first. *)
let rec is_prop_type ~type_of ctx = function
  | Sort _ -> Some false
  | Pi (_, _, a, b) -> is_prop_type ~type_of (a :: ctx) b
  | t -> (
    let rec spine n = function App (f, _) -> spine (n + 1) f | h -> (h, n) in
    let rec strip n ty = if n = 0 then Some ty else match ty with Pi (_, _, _, b) -> strip (n - 1) b | _ -> None in
    let head_type =
      match spine 0 t with
      | Bound k, n -> Option.map (fun ty -> (ty, [], n)) (List.nth_opt ctx k)
      | Const (c, us), n -> (
        match type_of c with
        | Some (ty, univs) when List.length univs = List.length us -> Some (ty, List.combine univs us, n)
        | Some _ | None -> None)
      | _ -> None
    in
    match head_type with
    | Some (ty, sub, n) -> (
      match strip n ty with Some (Sort l) -> Some (level_is_prop (subst_level sub l)) | Some _ | None -> None)
    | None -> None)

type record_test = Record | No_record | Undecided of int

(* Rocq's rule at instance 0, where no universe parameter is SProp, read on the Lean entry of a type with one
   constructor and a Sort (the types that have keys, [record_fields]): [ind] is a record when its constructor has a
   field, no field's type mentions [ind] (outside the np parameters, field [t]'s type sees [ind] as the bound variable
   np + t), and, when its Lean sort is Prop (SProp in Rocq), every field is a proof; a known relevant field makes it
   none, and a field whose type [is_prop_type] cannot read, with no relevant one, makes the answer [Undecided t]. *)
let record_at_0 ~type_of (ind : ind) =
  let np = List.length ind.params in
  (* the parameters' types, innermost first, then a stand-in for [ind]'s own, which no field reads *)
  let ctx0 = List.rev_map (fun (_, _, t) -> t) ind.params @ [ ind.ty ] in
  let rec fields t ctx acc = function
    | Pi (_, _, ty, b) -> if mentions ind (np + t) ty then None else fields (t + 1) (ty :: ctx) ((t, ty, ctx) :: acc) b
    | _ -> Some (List.rev acc)
  in
  match (ind.ctors, ind.ty) with
  | [ (_, (Pi _ as cty)) ], Sort l -> (
    match fields 0 ctx0 [] cty with
    | None -> No_record
    | Some _ when not (level_is_prop l) -> Record
    | Some fs -> (
      let answers = List.map (fun (t, ty, ctx) -> (t, is_prop_type ~type_of ctx ty)) fs in
      if List.exists (fun (_, a) -> a = Some false) answers then No_record
      else match List.find_opt (fun (_, a) -> a = None) answers with Some (t, _) -> Undecided t | None -> Record))
  | _ -> No_record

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

(* [Lean Check Ids Vectors] and [Lean Check Bindings]: the vector files (README, "Rocq ids", item 10). *)

let fail_line f lnum why = CErrors.user_err Pp.(str "line " ++ int lnum ++ str " of " ++ str f ++ str ": " ++ why)

let with_file ~command f k =
  match open_in_bin f with
  | exception Sys_error e -> CErrors.user_err Pp.(str command ++ str ": " ++ str e)
  | ch -> LeanParseShared.with_channel ch k

type vector_line = { v_fail : 'a. Pp.t -> 'a; v_name : string; v_inst : string; v_tag : string; v_target : string }

let fold_vectors ~command f line acc =
  let rec go ch lnum acc =
    match input_line ch with
    | exception End_of_file -> (lnum - 1, acc)
    | l -> (
      let fail why = fail_line f lnum why in
      match String.split_on_char '\t' l with
      | [ v_name; v_inst; v_tag; v_target ] ->
        go ch (lnum + 1) (line { v_fail = fail; v_name; v_inst; v_tag; v_target } acc)
      | _ -> fail Pp.(str "not four fields separated by tabs"))
  in
  with_file ~command f (fun ch -> go ch 1 acc)

let bound_tag tg =
  if String.starts_with ~prefix:"bound:" tg then Some (String.sub tg 6 (String.length tg - 6)) else None

let check_vectors ~binding f =
  let number l what s =
    match LeanParseShared.decimal s with Some v -> v | None -> l.v_fail Pp.(str "bad " ++ str what ++ str " " ++ str s)
  in
  let name l s =
    let comp n = function
      | `String c -> (try N.append n c with N.Malformed_utf8 -> l.v_fail Pp.(str "a component is not UTF-8"))
      | `Int v when v >= 0 -> N.append_num n v
      | _ -> l.v_fail Pp.(str "bad name " ++ str s)
    in
    match Yojson.Safe.from_string s with
    | `List (_ :: _ as cs) -> List.fold_left comp N.anon cs
    | _ -> l.v_fail Pp.(str "bad name " ++ str s)
    | exception Yojson.Json_error e -> l.v_fail Pp.(str "bad name " ++ str s ++ str ": " ++ str e)
  in
  let tagged l tg =
    match String.index_opt tg ':' with
    | Some k -> (String.sub tg 0 k, number l "tag" (String.sub tg (k + 1) (String.length tg - k - 1)))
    | None -> l.v_fail Pp.(str "bad tag " ++ str tg)
  in
  (* Whether the line's id is a Rocq identifier that no object has as its id (it decodes to nothing). An identifier
     Rocq refuses is left to the comparison, which it fails. *)
  let no_object id =
    match Names.Id.of_string id with
    | exception e when CErrors.noncritical e -> false
    | id -> Option.is_empty (N.of_rocq_id id)
  in
  let line l () =
    let n = name l l.v_name and i = number l "instance" l.v_inst and target = l.v_target in
    let check_id got =
      if no_object target then l.v_fail Pp.(str "the id " ++ str target ++ str " decodes to no object");
      if not (String.equal (Names.Id.to_string got) target) then
        l.v_fail Pp.(str "the vector gives " ++ str target ++ str ", the importer " ++ Names.Id.print got)
    in
    match (l.v_tag, bound_tag l.v_tag) with
    | "-", _ -> (
      match binding n i None with
      | Some (p, _) -> l.v_fail Pp.(str "the importer binds this name to " ++ str p ++ str ", the vector gives an id")
      | None -> check_id (N.rocq_id n i))
    | _, Some k -> (
      let k = if String.equal k "-" then None else Some (number l "constructor" k) in
      let vector = Pp.(str "the vector binds this name to " ++ str target) in
      match (binding n i k, k) with
      | Some (_, Some pos), None ->
        l.v_fail
          Pp.(
            vector ++ str " with no constructor position, the importer as constructor " ++ int pos
            ++ str " of its type")
      | Some (p, _), _ when String.equal p target -> ()
      | Some (p, _), _ -> l.v_fail Pp.(vector ++ str ", the importer to " ++ str p)
      | None, _ -> l.v_fail Pp.(vector ++ str ", the importer declares it"))
    | tg, None -> (
      match tagged l tg with
      | "field", m -> check_id (N.field_id n m i)
      | "nat", k -> check_id (N.lemma_id (N.rocq_id n i) `Nat k)
      | "rel", k -> check_id (N.lemma_id (N.rocq_id n i) `Rel k)
      | _ -> l.v_fail Pp.(str "bad tag " ++ str tg))
  in
  let lines, () = fold_vectors ~command:"Lean Check Ids Vectors" f line () in
  Feedback.msg_info Pp.(str "vectors: " ++ int lines ++ str " lines")
