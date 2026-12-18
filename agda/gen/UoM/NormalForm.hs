module UoM.NormalForm
  (NormUnit, one, atom, cons, (*:), merge, invert, (/:), scale, (^:), isOne, expo)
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

expo :: Ord k => k -> NormUnit k -> Integer
expo _ [] = 0
expo c ((a, i) : u) = (if c == a then i else 0) + expo c u

