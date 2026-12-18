{-@ LIQUID "--reflection" @-}
{-@ LIQUID "--ple" @-}

-- | Theorems about the unit normal form, checked by LiquidHaskell.
--
-- Each theorem is a function returning @()@. Its statement is the refinement
-- type in the comment above it and its body is the proof. Nothing here is
-- needed at runtime.
module UoM.Liquid.NormalForm.Theorems
    ( -- * Vocabulary
      expoList, stepUnit
    -- * Exponent laws
    , expoMul, expoInvert, expoDiv, expoScale, expoPow
    , expoFromList, expoDivideExponents
    -- * Equality of units
    , belowExpo, isOneSound, isOneComplete, sameSound, sameComplete
    -- * Substitution and solving
    , expoLeftover, expoSubst, solveSound, solveOccurs
    -- * The fresh variable step
    , freshInvertible, stepOccurs, stepExpo, stepShrinks
    ) where

import UoM.Liquid.NormalForm

------------------------------------------------------------------------
-- Vocabulary

-- | The exponent of an atom in a list of atom-exponent pairs.
{-@ reflect expoList @-}
expoList :: Eq k => k -> [(k, Integer)] -> Integer
expoList _ [] = 0
expoList c ((a, i) : xs) = (if c == a then i else 0) + expoList c xs

-- | The unifier's fresh variable step: the unit that results from
-- substituting a := b * r, where r is what is left of u without a, with its
-- exponents divided by minus the exponent of a.
{-@ reflect stepUnit @-}
{-@ stepUnit :: a:k -> k -> {u:NormUnit k | expo a u /= 0} -> NormUnit k @-}
stepUnit :: Ord k => k -> k -> NormUnit k -> NormUnit k
stepUnit a b u =
    subst a (mul (atom b) (divideExponents (negate (expo a u)) (leftover a u))) u

------------------------------------------------------------------------
-- Theorems

infixl 3 &&&

-- | Use two proofs together.
(&&&) :: () -> () -> ()
x &&& _ = x

-- | Multiplying units adds exponents.
{-@ expoMul :: c:k -> u:NormUnit k -> v:NormUnit k
            -> { expo c (mul u v) == expo c u + expo c v } / [size u + size v] @-}
expoMul :: Ord k => k -> NormUnit k -> NormUnit k -> ()
expoMul _ One _ = ()
expoMul _ Cons{} One = ()
expoMul c (Cons a i xs) (Cons b j ys)
    | a < b = expoMul c xs (Cons b j ys)
    | a == b = if i + j == 0 then expoMul c xs ys else expoMul c xs ys
    | otherwise = expoMul c (Cons a i xs) ys

-- | Inverting a unit negates exponents.
{-@ expoInvert :: c:k -> u:NormUnit k -> { expo c (invert u) == 0 - expo c u } @-}
expoInvert :: Eq k => k -> NormUnit k -> ()
expoInvert _ One = ()
expoInvert c (Cons _ _ u) = expoInvert c u

-- | Dividing units subtracts exponents.
{-@ expoDiv :: c:k -> u:NormUnit k -> v:NormUnit k
            -> { expo c (divU u v) == expo c u - expo c v } @-}
expoDiv :: Ord k => k -> NormUnit k -> NormUnit k -> ()
expoDiv c u v = expoMul c u (invert v) &&& expoInvert c v

{-@ expoScale :: c:k -> n:{Integer | n /= 0} -> u:NormUnit k
              -> { expo c (scale n u) == expo c u * n } @-}
expoScale :: Eq k => k -> Integer -> NormUnit k -> ()
expoScale _ _ One = ()
expoScale c n (Cons _ _ u) = expoScale c n u

-- | Raising a unit to a power multiplies exponents.
{-@ expoPow :: c:k -> u:NormUnit k -> n:Integer
            -> { expo c (pow u n) == expo c u * n } @-}
expoPow :: Eq k => k -> NormUnit k -> Integer -> ()
expoPow c u n = if n == 0 then () else expoScale c n u

-- | An atom below every atom of a unit has exponent zero in it.
{-@ belowExpo :: a:k -> u:NormUnit {v:k | a < v} -> { expo a u == 0 } @-}
belowExpo :: Eq k => k -> NormUnit k -> ()
belowExpo _ One = ()
belowExpo a (Cons _ _ u) = belowExpo a u

{-@ isOneSound :: u:{NormUnit k | isOne u} -> c:k -> { expo c u == 0 } @-}
isOneSound :: Eq k => NormUnit k -> k -> ()
isOneSound One _ = ()
isOneSound Cons{} _ = ()

-- | isOne is a complete test: a unit with every exponent zero is One.
{-@ isOneComplete :: u:NormUnit k -> (c:k -> { expo c u == 0 }) -> { isOne u } @-}
isOneComplete :: Eq k => NormUnit k -> (k -> ()) -> ()
isOneComplete One _ = ()
isOneComplete (Cons a _ u) h = h a &&& belowExpo a u

-- | The check the unifier makes, isOne (divU u v), holds exactly when u and
-- v give every atom the same exponent.
{-@ sameSound :: u:NormUnit k -> v:{NormUnit k | isOne (divU u v)} -> c:k
              -> { expo c u == expo c v } @-}
sameSound :: Ord k => NormUnit k -> NormUnit k -> k -> ()
sameSound u v c = isOneSound (divU u v) c &&& expoDiv c u v

{-@ sameAt :: u:NormUnit k -> v:NormUnit k -> (c:k -> { expo c u == expo c v })
           -> c:k -> { expo c (divU u v) == 0 } @-}
sameAt :: Ord k => NormUnit k -> NormUnit k -> (k -> ()) -> k -> ()
sameAt u v h c = h c &&& expoDiv c u v

{-@ sameComplete :: u:NormUnit k -> v:NormUnit k -> (c:k -> { expo c u == expo c v })
                 -> { isOne (divU u v) } @-}
sameComplete :: Ord k => NormUnit k -> NormUnit k -> (k -> ()) -> ()
sameComplete u v h = isOneComplete (divU u v) (sameAt u v h)

{-@ expoLeftover :: c:k -> a:k -> u:NormUnit k
                 -> { expo c (leftover a u) == (if c == a then 0 else expo c u) } @-}
expoLeftover :: Eq k => k -> k -> NormUnit k -> ()
expoLeftover _ _ One = ()
expoLeftover c a (Cons b i u)
    | a == b = leftover a (Cons b i u) `seq` expo c (Cons b i u) `seq` expoLeftover c a u
    | otherwise = leftover a (Cons b i u) `seq` expo c (Cons b i u) `seq` expoLeftover c a u

-- | The meaning of substitution: a's exponent is spent on copies of v.
{-@ expoSubst :: c:k -> a:k -> v:NormUnit k -> u:NormUnit k
              -> { expo c (subst a v u) == expo c v * expo a u + (if c == a then 0 else expo c u) } @-}
expoSubst :: Ord k => k -> k -> NormUnit k -> NormUnit k -> ()
expoSubst c a v u =
    expoMul c (pow v (expo a u)) (leftover a u)
    &&& expoPow c v (expo a u)
    &&& expoLeftover c a u

-- | Substituting a solution for its atom makes every exponent zero.
{-@ solveSound :: a:k -> u:NormUnit k
               -> r:{NormUnit k | pow r (0 - expo a u) == leftover a u}
               -> c:k -> { expo c (subst a r u) == 0 } @-}
solveSound :: Ord k => k -> NormUnit k -> NormUnit k -> k -> ()
solveSound a u r c =
    expoSubst c a r u
    &&& expoPow c r (negate (expo a u))
    &&& expoLeftover c a u

-- | A solution does not mention the atom that was solved for.
{-@ solveOccurs :: a:k -> u:{NormUnit k | expo a u /= 0}
                -> r:{NormUnit k | pow r (0 - expo a u) == leftover a u}
                -> { expo a r == 0 } @-}
solveOccurs :: Eq k => k -> NormUnit k -> NormUnit k -> ()
solveOccurs a u r = expoPow a r (negate (expo a u)) &&& expoLeftover a a u

-- | The unifier's other step substitutes a := b * r for a fresh b. That can
-- be undone with b := a / r, so the step neither loses nor invents solutions.
{-@ freshInvertible :: a:k -> b:{k | b /= a}
                    -> r:{NormUnit k | expo a r == 0 && expo b r == 0}
                    -> u:{NormUnit k | expo b u == 0}
                    -> c:k
                    -> { expo c (subst b (divU (atom a) r) (subst a (mul (atom b) r) u)) == expo c u } @-}
freshInvertible :: Ord k => k -> k -> NormUnit k -> NormUnit k -> k -> ()
freshInvertible a b r u c =
    expoSubst c b (divU (atom a) r) (subst a (mul (atom b) r) u)
    &&& expoSubst b a (mul (atom b) r) u
    &&& expoSubst c a (mul (atom b) r) u
    &&& expoMul c (atom b) r
    &&& expoMul b (atom b) r
    &&& expoDiv c (atom a) r

-- | A unit built from a list has the exponents of the list.
{-@ expoFromList :: c:k -> xs:[(k, Integer)]
                 -> { expo c (fromList xs) == expoList c xs } @-}
expoFromList :: Ord k => k -> [(k, Integer)] -> ()
expoFromList _ [] = ()
expoFromList c ((a, i) : xs) =
    expoMul c (pow (atom a) i) (fromList xs)
    &&& expoPow c (atom a) i
    &&& expoFromList c xs

-- | Dividing the exponents of a unit divides the exponent of each atom.
{-@ expoDivideExponents :: c:k -> d:{Integer | d /= 0} -> u:NormUnit k
                        -> { expo c (divideExponents d u) == quot (expo c u) d } @-}
expoDivideExponents :: Eq k => k -> Integer -> NormUnit k -> ()
expoDivideExponents _ _ One = ()
expoDivideExponents c d (Cons a i u) =
    if i `quot` d == 0
        then expoDivideExponents c d u &&& belowExpo a u
        else expoDivideExponents c d u &&& belowExpo a u

-- | What the fresh variable step substitutes mentions neither variable, as
-- 'freshInvertible' requires.
{-@ stepOccurs :: a:k -> b:{k | b /= a}
               -> u:{NormUnit k | expo a u /= 0 && expo b u == 0}
               -> { expo a (divideExponents (0 - expo a u) (leftover a u)) == 0
                    && expo b (divideExponents (0 - expo a u) (leftover a u)) == 0 } @-}
stepOccurs :: Eq k => k -> k -> NormUnit k -> ()
stepOccurs a b u =
    expoDivideExponents a (negate (expo a u)) (leftover a u)
    &&& expoDivideExponents b (negate (expo a u)) (leftover a u)
    &&& expoLeftover a a u
    &&& expoLeftover b a u

-- | After the fresh variable step the fresh variable has the exponent the
-- old one had, the old variable is gone, and every other atom is left with
-- the remainder of its exponent.
{-@ stepExpo :: a:k -> b:{k | b /= a}
             -> u:{NormUnit k | expo a u /= 0 && expo b u == 0}
             -> c:k
             -> { expo c (stepUnit a b u)
                    == (if c == b then expo a u
                        else (if c == a then 0 else rem (expo c u) (expo a u))) } @-}
stepExpo :: Ord k => k -> k -> NormUnit k -> k -> ()
stepExpo a b u c =
    expoSubst c a (mul (atom b) (divideExponents (negate (expo a u)) (leftover a u))) u
    &&& expoMul c (atom b) (divideExponents (negate (expo a u)) (leftover a u))
    &&& expoDivideExponents c (negate (expo a u)) (leftover a u)
    &&& expoLeftover c a u

-- | So every exponent but the fresh variable's is strictly smaller in
-- absolute value than the exponent divided by. This is what makes the
-- unifier's loop terminate.
{-@ stepShrinks :: a:k -> b:{k | b /= a}
                -> u:{NormUnit k | expo a u /= 0 && expo b u == 0}
                -> c:{k | c /= b}
                -> { (if expo c (stepUnit a b u) >= 0
                        then expo c (stepUnit a b u) else 0 - expo c (stepUnit a b u))
                     < (if expo a u >= 0 then expo a u else 0 - expo a u) } @-}
stepShrinks :: Ord k => k -> k -> NormUnit k -> k -> ()
stepShrinks a b u c = stepExpo a b u c
