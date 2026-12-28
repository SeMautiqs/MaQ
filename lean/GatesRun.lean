import MaQSharp.Gates
/-! Prints the matrices of the gates of `MaQSharp/Gates.lean`. Used by `check_gates.py`. -/
open MaQSharp Gate

def row (g : Gate) : String :=
  " ".intercalate (([g.m00, g.m01, g.m10, g.m11].flatMap fun x => [x.a, x.b, x.c, x.d]).map toString
    ++ [toString g.s])

def main : IO Unit := do
  for g in [gI, gX, gY, gZ, gH, gS, gT, gSdg, gTdg] do IO.println (row g)
  for n in List.range 16 do IO.println (row (r1 n))
  for k in List.range 8 do
    for g in [rzEven (2 * k), rx (2 * k), ry (2 * k)] do IO.println (row g)
