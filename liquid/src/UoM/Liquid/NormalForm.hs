{-# OPTIONS_GHC -Wno-unused-imports #-}
{-@ LIQUID "--reflection" @-}
{-@ LIQUID "--ple" @-}

-- | The normal form of a unit of measure: a signed multiset of atoms, strictly
-- sorted by atom and with no zero exponents. The invariant is part of the type
-- and is checked by LiquidHaskell.
--
-- The theorems about these operations are in "UoM.Liquid.NormalForm.Theorems".
module UoM.Liquid.NormalForm
    ( NormUnit(..)
    , size, toList
    -- * Operations
    , one, atom, cons, mul, invert, divU, scale, pow, isOne
    , leftover, subst, divideBy, solve
    , fromList, divisible, divideExponents
    -- * Meaning
    , expo
    ) where

-- Used in the specification of divideBy.
import Data.Maybe (isJust)

data NormUnit k = One | Cons k Integer (NormUnit k)
    deriving (Eq, Show)

{-@ data NormUnit k = One
      | Cons { nuAtom :: k
             , nuExpo :: {i:Integer | i /= 0}
             , nuRest :: NormUnit {v:k | nuAtom < v}
             }
  @-}

{-@ measure size @-}
{-@ size :: NormUnit k -> Nat @-}
size :: NormUnit k -> Int
size One = 0
size (Cons _ _ u) = 1 + size u

-- | The atoms of a unit with their exponents, in ascending order of atom.
toList :: NormUnit k -> [(k, Integer)]
toList One = []
toList (Cons a i u) = (a, i) : toList u

------------------------------------------------------------------------
-- Operations

-- | The group identity, the dimensionless unit.
{-@ reflect one @-}
one :: NormUnit k
one = One

-- | A unit made of a single atom.
{-@ reflect atom @-}
atom :: k -> NormUnit k
atom a = Cons a 1 One

-- | Put an atom on the front of a unit, unless its exponent is zero.
{-@ reflect cons @-}
{-@ cons :: a:k -> Integer -> NormUnit {v:k | a < v} -> NormUnit {v:k | a <= v} @-}
cons :: k -> Integer -> NormUnit k -> NormUnit k
cons a i u = if i == 0 then u else Cons a i u

-- | Multiplication, a merge that adds the exponents of atoms in both units.
{-@ reflect mul @-}
{-@ mul :: u:NormUnit k -> v:NormUnit k -> NormUnit k / [size u + size v] @-}
mul :: Ord k => NormUnit k -> NormUnit k -> NormUnit k
mul One v = v
mul (Cons a i xs) One = Cons a i xs
mul (Cons a i xs) (Cons b j ys)
    | a < b = Cons a i (mul xs (Cons b j ys))
    | a == b = cons a (i + j) (mul xs ys)
    | otherwise = Cons b j (mul (Cons a i xs) ys)

{-@ reflect invert @-}
invert :: NormUnit k -> NormUnit k
invert One = One
invert (Cons a i u) = Cons a (negate i) (invert u)

-- | Division of units.
{-@ reflect divU @-}
divU :: Ord k => NormUnit k -> NormUnit k -> NormUnit k
divU u v = mul u (invert v)

-- | Multiply every exponent by a non-zero integer.
{-@ reflect scale @-}
{-@ scale :: {n:Integer | n /= 0} -> NormUnit k -> NormUnit k @-}
scale :: Integer -> NormUnit k -> NormUnit k
scale _ One = One
scale n (Cons a i u) = Cons a (i * n) (scale n u)

-- | Raise a unit to an integer power.
{-@ reflect pow @-}
pow :: NormUnit k -> Integer -> NormUnit k
pow u n = if n == 0 then One else scale n u

{-@ reflect isOne @-}
isOne :: NormUnit k -> Bool
isOne One = True
isOne Cons{} = False

-- | Drop an atom from a unit.
{-@ reflect leftover @-}
{-@ leftover :: forall <p :: k -> Bool>. k -> NormUnit (k<p>) -> NormUnit (k<p>) @-}
leftover :: Eq k => k -> NormUnit k -> NormUnit k
leftover _ One = One
leftover a (Cons b i u) = if a == b then leftover a u else Cons b i (leftover a u)

-- | The exponent of an atom in a unit. This is the meaning of a unit: two
-- units are the same when they give every atom the same exponent.
{-@ reflect expo @-}
expo :: Eq k => k -> NormUnit k -> Integer
expo _ One = 0
expo c (Cons a i u) = (if c == a then i else 0) + expo c u

-- | Substitute the unit v for the atom a in the unit u.
{-@ reflect subst @-}
subst :: Ord k => k -> NormUnit k -> NormUnit k -> NormUnit k
subst a v u = mul (pow v (expo a u)) (leftover a u)

-- | Test whether all exponents in a unit are divisible by a non-zero integer.
{-@ reflect divisible @-}
{-@ divisible :: d:{Integer | d /= 0} -> NormUnit k -> Bool @-}
divisible :: Integer -> NormUnit k -> Bool
divisible _ One = True
divisible d (Cons _ i u) = i `rem` d == 0 && divisible d u

-- | Divide every exponent by a non-zero integer, failing if any exponent is
-- not a multiple of it, so exactly when the unit is not 'divisible' by it.
-- Each quotient is checked by multiplying it back.
{-@ divideBy :: d:{Integer | d /= 0} -> u:NormUnit k
             -> {m:Maybe ({r:NormUnit k | pow r d == u}) | isJust m <=> divisible d u} @-}
divideBy :: Integer -> NormUnit k -> Maybe (NormUnit k)
divideBy _ One = Just One
divideBy d (Cons a i u) =
    let q = i `quot` d in
    if q * d == i
        then case divideBy d u of
            Nothing -> Nothing
            Just r -> Just (Cons a q r)
        else Nothing

-- | Solve u = 1 for the atom a: the unit r such that substituting r for a in
-- u gives the dimensionless unit, when the exponent of a divides all the
-- others.
{-@ solve :: a:k -> u:NormUnit k
          -> Maybe ({r:NormUnit k | pow r (0 - expo a u) == leftover a u && expo a u /= 0}) @-}
solve :: Eq k => k -> NormUnit k -> Maybe (NormUnit k)
solve a u =
    let d = negate (expo a u) in
    if d == 0 then Nothing else divideBy d (leftover a u)

-- | Construct a unit from a list of atom-exponent pairs, as the product of
-- each atom raised to its exponent.
{-@ reflect fromList @-}
fromList :: Ord k => [(k, Integer)] -> NormUnit k
fromList [] = One
fromList ((a, i) : xs) = mul (pow (atom a) i) (fromList xs)

-- | Divide every exponent by a non-zero integer, rounding toward zero and
-- dropping the atoms whose exponent becomes zero.
{-@ reflect divideExponents @-}
{-@ divideExponents :: d:{Integer | d /= 0} -> NormUnit k -> NormUnit k @-}
divideExponents :: Integer -> NormUnit k -> NormUnit k
divideExponents _ One = One
divideExponents d (Cons a i u) = cons a (i `quot` d) (divideExponents d u)
