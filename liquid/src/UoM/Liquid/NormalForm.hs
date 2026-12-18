{-@ LIQUID "--reflection" @-}
{-@ LIQUID "--ple" @-}

-- | The normal form of a unit of measure: a signed multiset of atoms, strictly
-- sorted by atom and with no zero exponents. The invariant is part of the type
-- and is checked by LiquidHaskell, as are the theorems at the end.
module UoM.Liquid.NormalForm
    ( NormUnit(..)
    , size, toList
    -- * Operations
    , one, atom, cons, mul, invert, divU, scale, pow, isOne
    , leftover, subst, divideBy, solve
    -- * Meaning
    , expo
    -- * Theorems
    , expoMul, expoInvert, expoDiv, expoScale, expoPow
    , belowExpo, isOneSound, isOneComplete, sameSound, sameComplete
    , expoLeftover, expoSubst, solveSound, solveOccurs, freshInvertible
    ) where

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
invert (Cons a i u) = Cons a (0 - i) (invert u)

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
isOne (Cons _ _ _) = False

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

-- | Divide every exponent by a non-zero integer, failing if any exponent is
-- not a multiple of it. Each quotient is checked by multiplying it back, so
-- the result type holds without knowing anything about 'quot'.
{-@ divideBy :: d:{Integer | d /= 0} -> u:NormUnit k
             -> Maybe ({r:NormUnit k | pow r d == u}) @-}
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
    let d = 0 - expo a u in
    if d == 0 then Nothing else divideBy d (leftover a u)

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
expoMul _ (Cons _ _ _) One = ()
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
isOneSound (Cons _ _ _) _ = ()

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
    &&& expoPow c r (0 - expo a u)
    &&& expoLeftover c a u

-- | A solution does not mention the atom that was solved for.
{-@ solveOccurs :: a:k -> u:{NormUnit k | expo a u /= 0}
                -> r:{NormUnit k | pow r (0 - expo a u) == leftover a u}
                -> { expo a r == 0 } @-}
solveOccurs :: Eq k => k -> NormUnit k -> NormUnit k -> ()
solveOccurs a u r = expoPow a r (0 - expo a u) &&& expoLeftover a a u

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
