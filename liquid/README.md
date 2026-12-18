# uom-liquid

The normal form of a unit of measure, as used by the `uom-plugin` unifier,
with its specifications and proofs checked by [LiquidHaskell][lh].

The specifications are written in `{-@ ... @-}` comments, so this is an
ordinary Haskell package that builds with any GHC. LiquidHaskell is only
needed to check it.

## What is here

- `UoM.Liquid.NormalForm` has the data type and the operations on it. This is
  the module that `Data.UnitsOfMeasure.Unsafe.NormalForm` in `uom-quantity`
  wraps, with GHC's types and type variables as the atoms.
- `UoM.Liquid.NormalForm.Theorems` has theorems about those operations. Each
  is a function returning `()`. Its statement is the refinement type in the
  comment above it and its body is the proof. Nothing in it runs.
- `UoM.Liquid.Unify` has `decide`, which says what the unifier should do next
  with a unit. `unifyOne` in `Data.UnitsOfMeasure.Unsafe.Unify` of
  `uom-quantity` carries out what it decides.

A unit is a list of atoms with exponents. The data type is refined so that the
atoms are strictly ascending and no exponent is zero, and LiquidHaskell checks
that every operation keeps it that way. The meaning of a unit is given by
`expo`, the exponent it gives each atom.

What is proven:

- **Exponent laws.** `expo` turns `mul` into `+`, `invert` into negation,
  `divU` into subtraction and `pow` into `*`. `fromList` and
  `divideExponents` do what their names say to each exponent.
- **Equality of units.** `isOne (divU u v)` holds exactly when `u` and `v`
  give every atom the same exponent.
- **Solving.** If `solve a u` returns `r`, then substituting `r` for `a` in
  `u` gives the dimensionless unit, and `a` does not occur in `r`. `divideBy`
  succeeds exactly when the unit is `divisible`.
- **The fresh variable step.** Substituting `a := b * r` for a fresh `b` can
  be undone with `b := a / r`. Afterwards every exponent but that of `b` is
  strictly smaller in absolute value than the exponent of `a` was.
- **The decisions.** When `decide` says a unit is dimensionless, it is. When
  it says to solve for a variable with a unit, substituting that unit makes
  the unit dimensionless and the variable does not occur in it. When it says
  to take a fresh variable step, the unit it gives is the one the theorems
  about that step are stated for.

What is assumed or not covered:

- LiquidHaskell treats `<` and `==` on any `Ord` type as a total order. For
  `uom-quantity` that means `Ord Atom`, built on GHC's `cmpType`, is assumed
  to be one.
- The result rests on LiquidHaskell and the Z3 solver being right.
- `uom-quantity` is not itself checked, so the preconditions of these
  functions are not enforced where it calls them. It only reaches the ones
  with a precondition, `scale` and `divideBy`, through `pow` and `solve`,
  which test for zero themselves.
- The unifier's loop is in `Data.UnitsOfMeasure.Unsafe.Unify` and is not
  proven to terminate, only that each fresh variable step shrinks the
  exponents. Reducing a type family can give any unit at all.
- Nothing is proven about which atom `decide` picks or the order it looks at
  them in, only that what it then says to do is right.
- Everything specific to GHC: touchability, fresh variable supply, the occurs
  check inside type family arguments and type family reduction.

## Checking

You need GHC 9.14.1, which is the GHC that LiquidHaskell 0.9.14 works with,
and the [Z3][z3] solver on the path. Then from anywhere in the repository:

```
> liquid/check.sh
```

This builds the package with its `liquid` flag on, which adds the
LiquidHaskell plugin. It prints `LIQUID: SAFE` for each module it checks and
fails if any specification does not hold. Options are passed on to cabal:

```
> liquid/check.sh --project-file=cabal.dev.project
```

The check uses its own build directory, `dist-newstyle/liquid`, so it does
not disturb the ordinary build. LiquidHaskell writes HTML and other files
describing what it inferred to `.liquid` directories beside the sources.
These are ignored by git.

Run the check after any change to this package. Nothing else runs it.

## Compared with the Agda version

The `agda` package verifies the same normal form in Agda and extracts Haskell
with agda2hs. The two were written to compare the approaches. `uom-quantity`
uses this package, not that one.

| | Agda | LiquidHaskell |
| --- | --- | --- |
| The code that runs | Haskell generated from Agda | the Haskell that was checked |
| Sorted, no zeros invariant | proven preserved by each operation | part of the data type |
| Integer arithmetic | lemmas written by hand | done by Z3 |
| Division | nothing known about `quot` | `quot` and `rem` understood |
| Ordering laws on atoms | an explicit hypothesis | assumed silently |
| What has to be trusted | Agda's checker and agda2hs | LiquidHaskell and Z3 |

[lh]: https://ucsd-progsys.github.io/liquidhaskell/
[z3]: https://github.com/Z3Prover/z3
