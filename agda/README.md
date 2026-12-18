# uom-agda

Units of measure code written in [Agda][agda], checked there, and extracted to
Haskell with [agda2hs][agda2hs].

The Agda sources are in `src`. The Haskell that agda2hs generates from them is
committed in `gen`, so the `uom-agda` cabal package builds with GHC alone.
Agda is only needed to change the sources or to recheck the proofs.

## What is here

| Module | Compiled to Haskell | What it is |
| --- | --- | --- |
| `UoM.NormalForm` | yes | The normal form of a unit and its operations. Used by `uom-quantity`. |
| `UoM.NormalForm.Laws` | no | The operations are abelian group homomorphisms. |
| `UoM.NormalForm.Canonical` | no | The invariant, and that `isOne` is a complete test. |
| `UoM.NormalForm.Solve` | no | The unifier's solving step is correct. |
| `UoM.NormalForm.Fresh` | no | The unifier's fresh variable step is invertible. |
| `UoM.Unit`, `UoM.Quantity`, `UoM.Examples` | partly | A separate experiment, see below. |

### The verified normal form

`UoM.NormalForm` is the pure core of the `uom-plugin` unifier. A unit is a list
of atom-exponent pairs, generic in the type of atoms. The meaning of a unit is
given by `expo`, the exponent it gives each atom.

`Data.UnitsOfMeasure.Unsafe.NormalForm` in `uom-quantity` wraps this type with
GHC's types and type variables as the atoms, and `unifyOne` in
`Data.UnitsOfMeasure.Unsafe.Unify` calls `solve` and `subst` from it.

What is proven:

- **Laws.** `expo` turns `*:` into `+`, `invert` into `negate`, `/:` into
  subtraction and `^:` into `*`. Multiplication of units is commutative and
  associative in meaning.
- **Canonical.** Every operation keeps units strictly sorted by atom with no
  zero exponents. For such units, `isOne (u /: v)` holds exactly when `u` and
  `v` give every atom the same exponent.
- **Solve.** If `solve a u` returns `r`, then substituting `r` for `a` in `u`
  gives the dimensionless unit, and `a` does not occur in `r`.
- **Fresh.** Substituting `a := β * r` and then `β := a / r` gives back the
  original unit, for any `r` that mentions neither `a` nor `β`.

The proofs use no postulates, holes or termination pragmas of their own.

What is assumed or not covered:

- The `Ord` instance on atoms is lawful. In `uom-quantity` that is `Ord Atom`,
  which is built on GHC's `cmpType`.
- Nothing is proven about `quot`, which agda2hs only postulates. `divideBy`
  checks each quotient by multiplying it back, and the proofs rest on that
  check.
- That the unifier's loop terminates.
- Everything specific to GHC: touchability, fresh variable supply, the occurs
  check inside type family arguments and type family reduction.

### The erased units experiment

`UoM.Unit`, `UoM.Quantity` and `UoM.Examples` are a separate experiment in
having Agda check the units of user code. `Quantity a u` is indexed by an
erased unit, so the generated Haskell is a plain newtype with no unit index.

It shows that closed units need no proofs, since `(m/s^2) * kg` and `N`
normalise to the same thing, but that code polymorphic in units needs an
explicit `cast` along a proof where the `uom-plugin` solves the constraint
itself. Haskell callers of the generated code get no unit checking.

`should-fail/AddMassToAcceleration.agda` must be rejected by Agda.

## Tools

- Agda 2.9
- agda2hs 1.5, which is tagged on GitHub but not yet on Hackage:

  ```
  git clone --branch v1.5 https://github.com/agda/agda2hs
  cd agda2hs
  cabal install exe:agda2hs
  ```

agda2hs is itself a complete Agda typechecker, so a separate `agda` is only
needed for editor support. The scripts find the base library that ships with
agda2hs using `agda2hs locate`. To use it from an editor, register it once in
Agda's libraries file, which is `~/.agda/libraries` if `~/.agda` exists and
`~/.config/agda/libraries` otherwise:

```
agda2hs locate >> ~/.config/agda/libraries
```

## Scripts

- `./generate.sh` typechecks everything, including the proofs, writes the
  Haskell to `gen` and checks that the `should-fail` modules are rejected.
- `./check-gen.sh` fails if `gen` differs from what the Agda sources generate.

After changing anything in `src`, run `./generate.sh` and commit `gen` along
with the sources.

[agda]: https://agda.readthedocs.io
[agda2hs]: https://github.com/agda/agda2hs
