let parts t = Unix.localtime (Ptime.to_float_s t)

let date t : Ptime.date =
  let (tm : Unix.tm) = parts t in
  (tm.tm_year + 1900, tm.tm_mon + 1, tm.tm_mday)

let time t =
  let (tm : Unix.tm) = parts t in
  (tm.tm_hour, tm.tm_min)

let at ((year, month, day) : Ptime.date) ~hour ~minute =
  let (tm : Unix.tm) =
    {
      tm_sec = 0;
      tm_min = minute;
      tm_hour = hour;
      tm_mday = day;
      tm_mon = month - 1;
      tm_year = year - 1900;
      tm_wday = 0;
      tm_yday = 0;
      tm_isdst = false;
    }
  in
  Option.value (Ptime.of_float_s (fst (Unix.mktime tm))) ~default:Ptime.epoch

(* By noon, which no change of the clock moves into another day. *)
let next (year, month, day) =
  date (at (year, month, day + 1) ~hour:12 ~minute:0)

let rec after days date =
  if days <= 0 then date else after (days - 1) (next date)

let days_between a b =
  match (Ptime.of_date a, Ptime.of_date b) with
  | Some a, Some b -> fst (Ptime.Span.to_d_ps (Ptime.diff b a))
  | None, _ | _, None -> 0
