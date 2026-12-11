module R = Guitype.Reactive
module Color = Guitype.Color
module Drawing = Guitype.Drawing
module Canvas = Guitype.Canvas

type line =
  | Day of { name : string; date : string }
  | Event of {
      color : Color.t;
      all_day : bool;
      title : string;
      detail : string;
      on_open : unit -> unit;
    }
  | Note of string
  | Action of {
      text : string;
      on_act : unit -> unit;
      aside : (string * (unit -> unit)) option;
    }

type target = { place : int * bool; run : unit -> unit }

let same_place (line, aside) (other, other_aside) =
  line = other && Bool.equal aside other_aside

let height i = function
  | Event { detail = ""; _ } -> 1.75
  | Event _ -> 3.1
  | Note _ -> 2.
  | Day _ | Action _ -> if i = 0 then 2. else 2.8

let total lines = List.fold_left ( +. ) 0. (List.mapi height lines)
let muted : Drawing.color = Mixed (Panel_text, Panel, 0.43)

let draw_line ~hovered ~em ~right ~top i line =
  let bottom = top +. (height i line *. em) in
  let indent = em *. 1.1 in
  let row left : Drawing.rect = { left; top; right; bottom } in
  let is_over place = Option.equal same_place hovered (Some place) in
  let text ?align ?bold ?(left = 0.) color y =
    Drawing.text ?align ?bold ~within:(right -. left) color ~size:em
      {
        x =
          (match align with
          | Some Drawing.Right -> right
          | Some (Left | Center) | None -> left);
        y;
      }
  in
  let middle = Float.round (bottom -. em) in
  match line with
  | Day { name; date } ->
      [
        Drawing.text ~bold:true ~within:(right *. 0.6) Panel_text ~size:em
          { x = 0.; y = middle } name;
        text ~align:Right muted middle date;
      ]
  | Event { color; all_day; title; detail; on_open } ->
      let middle = Float.round (top +. (em *. 0.85)) and center = em *. 0.3 in
      let mark =
        if all_day then
          let half = em *. 0.18 in
          Drawing.rounded ~radius:half
            {
              left = center -. half;
              top = middle -. (em /. 2.);
              right = center +. half;
              bottom = middle +. (em /. 2.);
            }
        else Drawing.circle { x = center; y = middle } ~radius:(em *. 0.28)
      in
      [
        Drawing.fill (Rgb color) mark;
        text ~left:indent
          (if is_over (i, false) then Link else Panel_text)
          middle title;
        Drawing.area (row 0.) { place = (i, false); run = on_open };
      ]
      @
      if String.equal detail "" then []
      else [ text ~left:indent muted (middle +. (em *. 1.35)) detail ]
  | Note note -> [ text muted middle note ]
  | Action { text = action; on_act; aside } ->
      let color place : Drawing.color = if is_over place then Link else muted in
      let reach = em *. 0.32 in
      let plus =
        Drawing.
          [
            Move_to { x = 0.; y = middle };
            Line_to { x = reach *. 2.; y = middle };
            Move_to { x = reach; y = middle -. reach };
            Line_to { x = reach; y = middle +. reach };
          ]
      in
      [
        Drawing.stroke (color (i, false)) ~width:(em /. 8.) plus;
        text ~left:indent (color (i, false)) middle action;
        Drawing.area (row 0.) { place = (i, false); run = on_act };
      ]
      @ Option.fold aside ~none:[] ~some:(fun (aside, run) ->
          let left =
            right -. Drawing.text_width ~size:em aside -. (em *. 0.4)
          in
          [
            text ~align:Right (color (i, true)) middle aside;
            Drawing.area (row left) { place = (i, true); run };
          ])

let draw ~lines ~hovered ({ width; em; _ } : Drawing.size) =
  let (_ : float), drawn =
    List.fold_left_map
      (fun top (i, line) ->
        ( top +. (height i line *. em),
          draw_line ~hovered ~em ~right:width ~top i line ))
      0.
      (List.mapi (fun i line -> (i, line)) lines)
  in
  List.concat drawn

let make ~lines () =
  R.untrack @@ fun () ->
  let hovered, set_hovered =
    R.create_signal ~equals:(Option.equal same_place) None
  in
  let lines =
    R.create_memo ~equals:(fun _ _ -> false) (fun () -> R.get lines)
  in
  let draw size = draw ~lines:(R.get lines) ~hovered:(R.get hovered) size in
  Canvas.make ~width:(Const 8.)
    ~height:(Const (fun _ -> total (R.get lines)))
    ~draw:(Const draw)
    ~on_press:(fun { run; _ } -> run ())
    ~on_hover:(fun target ->
      R.set set_hovered (Option.map (fun { place; _ } -> place) target))
    ()
