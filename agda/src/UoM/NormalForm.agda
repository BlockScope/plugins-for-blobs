-- The normal form of a unit of measure: a signed multiset of atoms, kept as
-- a list of atom-exponent pairs that is sorted by atom and has no zero
-- exponents.
--
-- This is the pure core of Data.UnitsOfMeasure.Unsafe.NormalForm, generic in
-- the type of atoms. The proofs about it are in UoM.NormalForm.Laws.
module UoM.NormalForm where

open import Haskell.Prelude

private variable
  k : Set

NormUnit : Set → Set
NormUnit k = List (k × Integer)
{-# COMPILE AGDA2HS NormUnit #-}

infixl 7 _*:_ _/:_
infixr 8 _^:_

-- The group identity, the dimensionless unit.
one : NormUnit k
one = []
{-# COMPILE AGDA2HS one #-}

-- A unit made of a single atom.
atom : k → NormUnit k
atom a = (a , 1) ∷ []
{-# COMPILE AGDA2HS atom #-}

-- Put an atom on the front of a unit, unless its exponent is zero.
cons : k → Integer → NormUnit k → NormUnit k
cons a i u = if i == 0 then u else (a , i) ∷ u
{-# COMPILE AGDA2HS cons #-}

-- Multiplication, a merge that adds the exponents of atoms in both units.
_*:_ : ⦃ Ord k ⦄ → NormUnit k → NormUnit k → NormUnit k

-- Merge a non-empty unit, given as its head and tail, into another unit.
merge : ⦃ Ord k ⦄ → k × Integer → NormUnit k → NormUnit k → NormUnit k

[] *: v = v
(x ∷ xs) *: v = merge x xs v

merge x xs [] = x ∷ xs
merge x xs (y ∷ ys) = case compare (fst x) (fst y) of λ where
  LT → x ∷ (xs *: (y ∷ ys))
  EQ → cons (fst x) (snd x + snd y) (xs *: ys)
  GT → y ∷ merge x xs ys

{-# COMPILE AGDA2HS _*:_ #-}
{-# COMPILE AGDA2HS merge #-}

invert : NormUnit k → NormUnit k
invert [] = []
invert ((a , i) ∷ u) = (a , negate i) ∷ invert u
{-# COMPILE AGDA2HS invert #-}

_/:_ : ⦃ Ord k ⦄ → NormUnit k → NormUnit k → NormUnit k
u /: v = u *: invert v
{-# COMPILE AGDA2HS _/:_ #-}

-- Multiply every exponent by an integer.
scale : Integer → NormUnit k → NormUnit k
scale _ [] = []
scale n ((a , i) ∷ u) = (a , i * n) ∷ scale n u
{-# COMPILE AGDA2HS scale #-}

_^:_ : NormUnit k → Integer → NormUnit k
u ^: n = if n == 0 then [] else scale n u
{-# COMPILE AGDA2HS _^:_ #-}

isOne : NormUnit k → Bool
isOne [] = True
isOne (_ ∷ _) = False
{-# COMPILE AGDA2HS isOne #-}

-- The exponent of an atom in a unit. This is the meaning of a unit: two
-- units are the same when they give every atom the same exponent.
expo : ⦃ Ord k ⦄ → k → NormUnit k → Integer
expo _ [] = 0
expo c ((a , i) ∷ u) = (if c == a then i else 0) + expo c u
{-# COMPILE AGDA2HS expo #-}
