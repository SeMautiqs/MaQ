import MaQSharp.Canon
/-! Runs `canon` on the vectors of the standard input, one per line, as lists of integers with
four numbers for each amplitude. Used by `check_canon.py`. -/
open MaQSharp

def toZw : List Int → List Zw
  | a :: b :: c :: d :: l => ⟨a, b, c, d⟩ :: toZw l
  | _ => []

def main : IO Unit := do
  let h ← IO.getStdin
  for line in (← h.readToEnd).splitOn "\n" do
    if line.trimAscii.toString ≠ "" then
      let l := ((line.splitOn " ").filter (· ≠ "")).map String.toInt!
      let v := canon (toZw l)
      IO.println (" ".intercalate (v.flatMap fun x => [toString x.a, toString x.b, toString x.c, toString x.d]))
