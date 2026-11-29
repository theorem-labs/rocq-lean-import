From LeanImport Require Import Lean ULiftCumulativeRegistration.

(* README.md, "Rocq ids", item 10: an export that defines ULift.down, as an export that uses it does, in a module that
   loads ULiftCumulativeRegistration. dumps/lean434/transport_work.ndjson holds ULift (line 88) and ULift.down (line
   674): the import binds ULift at instance 0 to ULift_cumul and, with it, ULift.down to ULift_down_cumul; the
   export's ULift.down then declares it under its own id, ULift_down, which replaces that binding. Lean Print Ids shows
   a - line for it and no ULift_down_cumul, and Lean Print Bindings, the bound list, has no ULift.down line.
   tests/ids_ulift_down.expect checks the logs. *)
Set Lean Error Mode "Skip".
Redirect "ids_ulift_down_a.log" Lean Import "../dumps/lean434/transport_work.ndjson" 1 89.
Redirect "ids_ulift_down.log" Lean Import "../dumps/lean434/transport_work.ndjson" 674 675.
Redirect "ids_ulift_down_map.log" Lean Print Ids.
Redirect "ids_ulift_down_bindings.log" Lean Print Bindings.
