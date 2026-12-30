# Proofs in Lean

Lean 4 proofs of the results of the paper on symbolic amplitudes (Proposition 1, App. A) and on
the canonical form of the numeric blocks (Proposition 2, App. A). There is no `sorry`, and the only axioms are the
standard ones of Lean (`axioms.txt`).

| Result | Theorem | File |
|---|---|---|
| Proposition 1 for `check` | `check_sound` | `MaQSharp/Soundness.lean` |
| Proposition 1 for `mc`, also for infinite executions | `mc_sound` | `MaQSharp/Soundness.lean` |
| The tests of `CheckZero` and of the release of a qubit hold for every value | `notZero_sound`, `zero_of_isZero` | `MaQSharp/Soundness.lean` |
| Dividing by a common factor and splitting a qubit keep the state, up to nonzero factors | `same_factor`, `same_split` | `MaQSharp/Soundness.lean` |
| All the gates and rotations of the tool are unitary, up to the factor `1/√2` that is omitted, with any number of controls | `gates_unitary`, `rotations_unitary`, `ctlM_adjoint`, `ctlM_unitary` | `MaQSharp/Gates.lean` |
| Hence, they satisfy the hypotheses on gates of Proposition 1, and so do their products | `gate_inv`, `Inv.comp` | `MaQSharp/Gates.lean` |
| The equations on amplitudes are identities; two normal forms of the same expression | `Amplitudes.*`, `two_normal_forms` | `MaQSharp/Amplitudes.lean` |
| The ring of the amplitudes is an integral domain, without equations and with `Σ \|a_i\|² = 1` | `Amp.isDomain` | `MaQSharp/Normalization.lean` |
| Proposition 2: two numeric blocks have the same canonical form iff they are equal up to a global factor | `canon_unique` | `MaQSharp/Canon.lean` |
| The canonical form is the same state, up to a global factor | `canon_proportional` | `MaQSharp/Canon.lean` |
| `Z[ω]` is Euclidean, and the algorithm of Maude computes the gcd | `nrm_zrem_lt`, `zgcd_spec` | `MaQSharp/Gcd.lean` |
| Units of `Z[ω]` | `Zw.unit_form` | `MaQSharp/Zomega.lean` |

## Reading the proofs

Open `walkthrough/index.html` in a browser: it does not need Lean. It goes through the two propositions lemma by
lemma, and shows, for each line, the known facts and what is left to prove, with an explanation of the main steps. The data come
from Lean, with `python3 walkthrough/build.py` (after `lake build`).

## Scope

The proofs are about a mathematical model, and not about the Maude code.

- **Proposition 1.** A program is an arbitrary function from classical configurations to the next
  action: a gate, a measurement (`M`, `Reset`, or the joint one of `Measure`), a test of `|0⟩`, or a random value. The translation from Q#, the
  equations on classical data, and the rules of Maude are not modelled: we assume that they give this
  action. The register is fixed. The canonical form is any function that keeps the state up to
  nonzero factors, and the test of zero is any one that only accepts expressions equal to 0, so
  confluence is not assumed. The initial state and the vectors of the condition must not be 0 for the value.
- **Integral domain.** The modules `SYMBOLIC` and `SYMBOLIC4` have one equation `Σ |a_i|² = 1`. `SYMBOLIC2`,
  with two independent ones, is not covered.
- **Canonical form.** `canon` has the same steps as `phase(zscale(V))` in
  `maqsharp/qsharp-state.maude`: Euclid's algorithm, the power of `1 + √2`, and the rotation. Maude
  first divides by integers and by `√2`, and skips Euclid's algorithm if the gcd of the norms is 1;
  `canon_smul` and `gcd_skipped` show that this does not change the result. The kets of a block are
  in a list. Splitting a state into blocks is not part of the uniqueness.
- `check_canon.py` compares `canon` with `phase(scale(V))` of Maude on random blocks: they coincide on
  the 15,000 blocks of the seeds 1, 2, and 3.

- `check_gates.py` checks that the matrices of the 49 gates (9 constant ones and the rotations by multiples of `π/4`)
  are those of the Maude code.

## How to check the proofs

With [elan](https://github.com/leanprover/elan) and network access (Lean 4.33.0 and Mathlib v4.33.0):

```
cd lean
lake exe cache get                 # compiled Mathlib
lake build
lake env lean Axioms.lean          # must be equal to axioms.txt
python3 check_canon.py 5000 1      # needs Maude
python3 check_gates.py             # needs Maude
```
