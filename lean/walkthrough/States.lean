import Lean

/-!
Writes, as JSON, the goals before and after every tactic of a Lean file. It is used by `build.py`.

Usage (in the folder `lean`, after `lake build`):
`lake env lean --run walkthrough/States.lean MaQSharp/Soundness.lean out.json`
-/

open Lean Elab Meta

def goalsStr (ci : ContextInfo) (mctx : MetavarContext) (gs : List MVarId) : IO (Array String) := do
  let ci := { ci with mctx := mctx }
  let mut r := #[]
  for g in gs do
    let s ← ci.runMetaM {} (do return toString (← Meta.ppGoal g))
    r := r.push s
  return r

partial def go (fm : FileMap) (ci? : Option ContextInfo) (t : InfoTree) : StateT (Array Json) IO Unit := do
  match t with
  | .context c t => go fm (c.mergeIntoOuter? ci?) t
  | .hole _ => pure ()
  | .node i cs =>
    if let (some ci, .ofTacticInfo ti) := (ci?, i) then
      if let (some a, some b) := (ti.stx.getPos? true, ti.stx.getTailPos? true) then
        let p := fm.toPosition a; let q := fm.toPosition b
        let bf ← goalsStr ci ti.mctxBefore ti.goalsBefore
        let af ← goalsStr ci ti.mctxAfter ti.goalsAfter
        modify (·.push (Json.mkObj [("l", p.line), ("c", p.column), ("el", q.line), ("ec", q.column),
          ("k", toString ti.stx.getKind), ("b", toJson bf), ("a", toJson af)]))
    let ci? := i.updateContext? ci?
    for c in cs do go fm ci? c

unsafe def main (args : List String) : IO Unit := do
  initSearchPath (← findSysroot)
  enableInitializersExecution
  let file := args[0]!
  let input ← IO.FS.readFile file
  let ictx := Parser.mkInputContext input file
  let (header, ps, msgs) ← Parser.parseHeader ictx
  let (env, msgs) ← processHeader header {} msgs ictx
  let cs := { Command.mkState env msgs {} with infoState := { enabled := true } }
  let s ← IO.processCommands ictx ps cs
  for m in s.commandState.messages.toList do
    if m.severity == .error then IO.eprintln (← m.toString)
  let mut out := #[]
  for t in s.commandState.infoState.trees do
    let (_, a) ← (go ictx.fileMap none t).run #[]
    out := out ++ a
  IO.FS.writeFile args[1]! (Json.arr out).compress
