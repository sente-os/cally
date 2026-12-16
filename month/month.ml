module R = Guitype.Reactive
module Canvas = Guitype.Canvas
module Color = Guitype.Color
module Drawing = Guitype.Drawing
module Locale = Guitype.Locale

let days_shown = 42

let same ((year, month, day) : Ptime.date) ((year', month', day') : Ptime.date)
    =
  year = year' && month = month' && day = day'

let after (date : Ptime.date) days =
  match
    Option.bind (Ptime.of_date date) (fun t ->
        Ptime.add_span t (Ptime.Span.v (days, 0L)))
  with
  | Some t -> Ptime.to_date t
  | None -> date

let place : Ptime.weekday -> int = function
  | `Sun -> 0
  | `Mon -> 1
  | `Tue -> 2
  | `Wed -> 3
  | `Thu -> 4
  | `Fri -> 5
  | `Sat -> 6

let days ~first_weekday ((year, month, _) : Ptime.date) =
  let first = (year, month, 1) in
  match Ptime.of_date first with
  | None -> []
  | Some t ->
      let before = (place (Ptime.weekday t) - place first_weekday + 7) mod 7 in
      List.init days_shown (fun i -> after first (i - before))

let shift ((year, month, day) as date : Ptime.date) months =
  let month = (year * 12) + month - 1 + months in
  let rec fit day =
    let date = (month / 12, (month mod 12) + 1, day) in
    match Ptime.of_date date with
    | Some _ -> Some date
    | None -> if day > 28 then fit (day - 1) else None
  in
  Option.value (fit day) ~default:date

let week : Ptime.weekday list = [ `Sun; `Mon; `Tue; `Wed; `Thu; `Fri; `Sat ]

type target = Day of Ptime.date | Turn of int

let turns = [ -1; 0; 1 ]
let muted ground ink part : Drawing.color = Mixed (ground, ink, part)

type plan = {
  em : float;
  title : float;
  column : int -> float;
  row : int -> float;
  turner : int -> Drawing.rect;
}

let edge = 1.
let title_height = 2.2
let weekdays_height = 2.
let week_height = 2.65
let width = 24.5
let height = title_height +. weekdays_height +. (week_height *. 6.) +. 0.1

let plan ({ width; height; em; _ } : Drawing.size) =
  let title = Float.ceil (em *. title_height) in
  let header = title +. Float.ceil (em *. weekdays_height) in
  let part whole i count = Float.round (whole *. Float.of_int i /. count) in
  let turner turn : Drawing.rect =
    let size = Float.round (em *. 1.8) in
    let left = width -. edge -. (size *. Float.of_int (2 - turn)) in
    let top = Float.round ((title -. size) /. 2.) in
    { left; top; right = left +. size; bottom = top +. size }
  in
  {
    em;
    title;
    column = (fun i -> edge +. part (width -. (edge *. 2.)) i 7.);
    row = (fun i -> header +. part (height -. edge -. header) i 6.);
    turner;
  }

let cell plan i : Drawing.rect =
  {
    left = plan.column (i mod 7);
    top = plan.row (i / 7);
    right = plan.column ((i mod 7) + 1);
    bottom = plan.row ((i / 7) + 1);
  }

let middle ({ left; top; right; bottom } : Drawing.rect) : Drawing.point =
  { x = (left +. right) /. 2.; y = (top +. bottom) /. 2. }

(* The month's days, as one shape; [inset] draws it so far within them, as
   a line of twice that width is drawn on whole pixels on every side. *)
let outline ?(inset = 0.) plan ~first ~last =
  let top = plan.row (first / 7) and bottom = plan.row ((last / 7) + 1) in
  let start = plan.column (first mod 7)
  and stop = plan.column ((last mod 7) + 1) in
  let left = plan.column 0 and right = plan.column 7 in
  let corner x y (across, down) : Drawing.point =
    { x = x +. (across *. inset); y = y +. (down *. inset) }
  in
  let last_step =
    if stop < right then
      let y = plan.row (last / 7) in
      [ corner right y (-1., -1.); corner stop y (-1., -1.) ]
    else []
  and first_step =
    if start > left then
      let y = plan.row ((first / 7) + 1) in
      [ corner left y (1., 1.); corner start y (1., 1.) ]
    else []
  in
  Drawing.polygon ~radius:(plan.em *. 0.55)
    ([ corner start top (1., 1.); corner right top (-1., 1.) ]
    @ last_step
    @ [ corner stop bottom (-1., -1.); corner left bottom (1., -1.) ]
    @ first_step)

let draw_turner plan ~hovered turn =
  let { em; _ } = plan and frame = plan.turner turn in
  let over = Option.equal Int.equal hovered (Some turn) in
  let sign = muted Panel_text Panel (if over then 0.31 else 0.51) in
  let ({ x; y } as middle : Drawing.point) = middle frame in
  let reach = em *. 0.36 in
  let shape =
    if turn = 0 then Drawing.circle middle ~radius:(reach *. 0.95)
    else
      let tip = reach *. Float.of_int turn in
      let back = x -. (tip *. 0.8) and half = reach *. 1.1 in
      Drawing.polygon
        [
          { x = x +. tip; y };
          { x = back; y = y -. half };
          { x = back; y = y +. half };
        ]
  in
  (if over then
     [
       Drawing.fill
         (muted Panel_text Panel 0.9)
         (Drawing.rounded ~radius:(em *. 0.4) frame);
     ]
   else [])
  @ [ Drawing.fill sign shape; Drawing.area frame (Turn turn) ]

let draw_marks plan ({ top; bottom; _ } as cell : Drawing.rect) colors =
  let colors = List.filteri (fun i _ -> i < 3) colors in
  let radius = Float.max 1.5 (plan.em /. 7.) in
  let step = radius *. 3. in
  let x =
    (middle cell).x -. (step *. Float.of_int (List.length colors - 1) /. 2.)
  in
  let y = top +. ((bottom -. top) *. 0.78) in
  List.mapi
    (fun i color ->
      Drawing.fill (Rgb color)
        (Drawing.circle { x = x +. (step *. Float.of_int i); y } ~radius))
    colors

let draw_day plan ~cell ~in_month ~is_today ~is_selected ~marks date =
  let { em; _ } = plan
  and ({ left; top; right; bottom } : Drawing.rect) = cell in
  let _year, _month, number = date in
  let { x; y } : Drawing.point = middle cell in
  let tall = bottom -. top -. (em *. 0.3) in
  let half = tall *. 1.15 /. 2. in
  let inner =
    Drawing.rounded ~radius:(em *. 0.4)
      {
        left = x -. half;
        top = y -. (tall /. 2.);
        right = x +. half;
        bottom = y +. (tall /. 2.);
      }
  in
  (if is_today then [ Drawing.stroke Link ~width:(em /. 8.) inner ]
   else if is_selected then
     let ground =
       if in_month then muted Document_text Document 0.86
       else muted Panel_text Panel 0.88
     in
     [ Drawing.fill ground inner ]
   else [])
  @ [
      Drawing.text ~align:Center ~bold:is_today
        (if in_month then Document_text else muted Panel_text Panel 0.55)
        ~size:em
        { x = (left +. right) /. 2.; y = top +. ((bottom -. top) *. 0.46) }
        (Int.to_string number);
    ]
  @ draw_marks plan cell (marks date)
  @ [ Drawing.area cell (Day date) ]

let draw ~title ~weekdays ~days ~today ~selected ~marks ~hovered size =
  let plan = plan size in
  let { em; _ } = plan in
  let in_month ((_, month, _) : Ptime.date) =
    let _, shown, _ = selected in
    month = shown
  in
  let ground =
    match List.find_index in_month days with
    | None -> []
    | Some first ->
        let last = first + List.length (List.filter in_month days) - 1 in
        let line = Float.max 1. (Float.round (em /. 12.)) in
        [
          Drawing.fill Document (outline plan ~first ~last);
          Drawing.stroke
            (muted Panel (Rgb Color.black) 0.4)
            ~width:line
            (outline ~inset:(line /. 2.) plan ~first ~last);
        ]
  in
  let weekday i name =
    Drawing.text ~align:Center
      (muted Panel_text Panel 0.43)
      ~size:em
      {
        x = (plan.column i +. plan.column (i + 1)) /. 2.;
        y = (plan.title +. plan.row 0) /. 2.;
      }
      name
  in
  let day i date =
    draw_day plan ~cell:(cell plan i) ~in_month:(in_month date)
      ~is_today:(same date today) ~is_selected:(same date selected) ~marks date
  in
  List.concat
    [
      [
        Drawing.text ~bold:true Panel_text ~size:(em *. 1.25)
          { x = 0.; y = plan.title /. 2. }
          title;
      ];
      List.concat_map (draw_turner plan ~hovered) turns;
      List.mapi weekday weekdays;
      ground;
      List.concat (List.mapi day days);
    ]

let make ~today ~selected ?(marks = R.Const (fun _ -> [])) ?first_weekday
    ~on_select () =
  R.untrack @@ fun () ->
  let hovered, set_hovered =
    R.create_signal ~equals:(Option.equal Int.equal) None
  in
  let first_weekday () =
    match first_weekday with
    | Some day -> R.get day
    | None -> Locale.first_weekday ()
  in
  let weekdays () =
    let first = place (first_weekday ()) in
    List.mapi
      (fun i _ ->
        let day = List.nth_opt week ((first + i) mod 7) in
        Locale.weekday_initial (Option.value day ~default:`Sun))
      week
  in
  let draw size =
    let selected = R.get selected in
    draw ~title:(Locale.month selected) ~weekdays:(weekdays ())
      ~days:(days ~first_weekday:(first_weekday ()) selected)
      ~today:(R.get today) ~selected ~marks:(R.get marks)
      ~hovered:(R.get hovered) size
  in
  let step days = on_select (after (R.get selected) days) in
  let turn months =
    on_select
      (if months = 0 then R.get today else shift (R.get selected) months)
  in
  Canvas.make ~width:(Const width)
    ~height:(Const (fun _ -> height))
    ~draw:(Const draw)
    ~on_press:(function
      | Day date -> on_select date | Turn months -> turn months)
    ~on_hover:(function
      | Some (Turn months) -> R.set set_hovered (Some months)
      | Some (Day _) | None -> R.set set_hovered None)
    ~on_key:(function
      | Left -> step (-1)
      | Right -> step 1
      | Up -> step (-7)
      | Down -> step 7
      | Page_up -> turn (-1)
      | Page_down -> turn 1
      | Home -> turn 0
      | End | Enter | Escape | Backspace | Delete | Char _ | Command _ -> ())
    ()
