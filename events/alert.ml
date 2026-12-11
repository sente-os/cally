type t = Never | Before of int

let equal a b =
  match (a, b) with
  | Never, Never -> true
  | Before a, Before b -> Int.equal a b
  | Never, Before _ | Before _, Never -> false

let nine_that_day = Before (-9 * 60)
let nine_the_day_before = Before (15 * 60)
let usual ~all_day = if all_day then nine_that_day else Before 15

let usual_choices ~all_day =
  if all_day then [ Never; nine_that_day; nine_the_day_before ]
  else
    [
      Never;
      Before 0;
      Before 5;
      Before 15;
      Before 30;
      Before 60;
      Before (24 * 60);
    ]

let choices ~all_day chosen =
  let usual = usual_choices ~all_day in
  if List.exists (equal chosen) usual then usual else usual @ [ chosen ]

let instant ~all_day ~starts = function
  | Never -> None
  (* By the clock on the wall, as the day may be one it changes on. *)
  | Before minutes when all_day ->
      Some (Local.at (Local.date starts) ~hour:0 ~minute:(-minutes))
  | Before minutes -> Ptime.sub_span starts (Ptime.Span.of_int_s (minutes * 60))

let of_instant ~all_day ~starts = function
  | None -> Never
  | Some alert -> (
      let is choice =
        Option.equal Ptime.equal (Some alert) (instant ~all_day ~starts choice)
      in
      match List.find_opt is (usual_choices ~all_day) with
      | Some choice -> choice
      | None ->
          Before
            (Float.to_int (Ptime.Span.to_float_s (Ptime.diff starts alert)) / 60)
      )

let on_the_day a b =
  let year, month, day = Local.date a and year', month', day' = Local.date b in
  year = year' && month = month' && day = day'

let count n one =
  Printf.sprintf "%d %s%s before" n one (if n = 1 then "" else "s")

let to_string ~time ~all_day ~starts alert =
  match (alert, instant ~all_day ~starts alert) with
  | Never, _ | Before _, None -> "None"
  | Before _, Some at when all_day && on_the_day at starts ->
      "On the day at " ^ time at
  | Before minutes, Some at when all_day && minutes > 0 && minutes <= 24 * 60 ->
      "The day before at " ^ time at
  | Before 0, Some _ -> "At the start"
  | Before n, Some _ when n > 0 && n mod (24 * 60) = 0 ->
      count (n / (24 * 60)) "day"
  | Before n, Some _ when n > 0 && n mod 60 = 0 -> count (n / 60) "hour"
  | Before n, Some _ when n > 0 -> count n "minute"
  | Before _, Some at -> "At " ^ time at
