(** Days and their events, one under another. *)

type line =
  | Day of { name : string; date : string }
  | Event of {
      color : Guitype.Color.t;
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

val make : lines:line list Guitype.Reactive.accessor -> unit -> Guitype.View.t
