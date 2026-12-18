module UoM.NormalForm
  (NormUnit, one, atom, cons, (*:), merge, invert, (/:), scale, (^:), isOne, leftover, consMaybe, divideBy, divideExact, expo, subst, solve)
where

type NormUnit k = [(k, Integer)]

one :: NormUnit k
one = []

atom :: k -> NormUnit k
atom a = [(a, 1)]

cons :: k -> Integer -> NormUnit k -> NormUnit k
cons a i u = if i == 0 then u else (a, i) : u

infixl 7 *:
(*:) :: Ord k => NormUnit k -> NormUnit k -> NormUnit k
[] *: v = v
(x : xs) *: v = merge x xs v

merge ::
        Ord k => (k, Integer) -> NormUnit k -> NormUnit k -> NormUnit k
merge x xs [] = x : xs
merge x xs (y : ys)
  = case compare (fst x) (fst y) of
        LT -> x : (xs *: (y : ys))
        EQ -> cons (fst x) (snd x + snd y) (xs *: ys)
        GT -> y : merge x xs ys

invert :: NormUnit k -> NormUnit k
invert [] = []
invert ((a, i) : u) = (a, negate i) : invert u

infixl 7 /:
(/:) :: Ord k => NormUnit k -> NormUnit k -> NormUnit k
u /: v = u *: invert v

scale :: Integer -> NormUnit k -> NormUnit k
scale _ [] = []
scale n ((a, i) : u) = (a, i * n) : scale n u

infixr 8 ^:
(^:) :: NormUnit k -> Integer -> NormUnit k
u ^: n = if n == 0 then [] else scale n u

isOne :: NormUnit k -> Bool
isOne [] = True
isOne (_ : _) = False

leftover :: Ord k => k -> NormUnit k -> NormUnit k
leftover _ [] = []
leftover a (x : u)
  = if a == fst x then leftover a u else x : leftover a u

consMaybe ::
          k -> Integer -> Maybe (NormUnit k) -> Maybe (NormUnit k)
consMaybe _ _ Nothing = Nothing
consMaybe a i (Just u) = Just ((a, i) : u)

divideBy :: Integer -> NormUnit k -> Maybe (NormUnit k)
divideBy _ [] = Just []
divideBy d ((a, i) : u)
  = if quot i d * d == i then consMaybe a (quot i d) (divideBy d u)
      else Nothing

divideExact :: Integer -> NormUnit k -> Maybe (NormUnit k)
divideExact d u = if d == 0 then Nothing else divideBy d u

expo :: Ord k => k -> NormUnit k -> Integer
expo _ [] = 0
expo c ((a, i) : u) = (if c == a then i else 0) + expo c u

subst :: Ord k => k -> NormUnit k -> NormUnit k -> NormUnit k
subst a v u = (v ^: expo a u) *: leftover a u

solve :: Ord k => k -> NormUnit k -> Maybe (NormUnit k)
solve a u = divideExact (negate (expo a u)) (leftover a u)

