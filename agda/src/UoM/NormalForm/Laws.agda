-- Proofs that the operations on unit normal forms are what they claim to be:
-- reading off exponents with `expo` turns multiplication of units into
-- addition, inversion into negation and powers into multiplication.
--
-- Nothing here is compiled to Haskell.
module UoM.NormalForm.Laws where

open import Haskell.Prelude
open import Haskell.Law.Equality
open import Haskell.Law.Eq
open import Haskell.Law.Ord
open import Haskell.Law.Num.Integer

open import UoM.NormalForm

------------------------------------------------------------------------
-- Integer arithmetic

-- (p + x) + (q + y) ≡ (p + q) + (x + y)
interchange : (p x q y : Integer) → (p + x) + (q + y) ≡ (p + q) + (x + y)
interchange p x q y =
  trans (addInteger-assoc p x (q + y))
    (trans (cong (p +_)
             (trans (sym (addInteger-assoc x q y))
               (trans (cong (_+ y) (addInteger-comm x q))
                 (addInteger-assoc q x y))))
      (sym (addInteger-assoc p q (x + y))))

-- q + (p + y) ≡ p + (q + y)
swap : (q p y : Integer) → q + (p + y) ≡ p + (q + y)
swap q p y =
  trans (sym (addInteger-assoc q p y))
    (trans (cong (_+ y) (addInteger-comm q p))
      (addInteger-assoc p q y))

negate-invˡ : (x : Integer) → negate x + x ≡ 0
negate-invˡ x = trans (addInteger-comm (negate x) x) (n-n≡0-Integer x)

-- Inverses are unique.
negate-unique : (x y : Integer) → x + y ≡ 0 → y ≡ negate x
negate-unique x y h =
  trans (sym (addInteger-idˡ y))
    (trans (cong (_+ y) (sym (negate-invˡ x)))
      (trans (addInteger-assoc (negate x) x y)
        (trans (cong (negate x +_) h)
          (addInteger-idʳ (negate x)))))

negate-add : (x y : Integer) → negate (x + y) ≡ negate x + negate y
negate-add x y =
  sym (negate-unique (x + y) (negate x + negate y)
    (trans (interchange x y (negate x) (negate y))
      (trans (cong (_+ (y + negate y)) (n-n≡0-Integer x))
        (trans (addInteger-idˡ (y + negate y)) (n-n≡0-Integer y)))))

------------------------------------------------------------------------
-- Exponents

module _ {k : Set} ⦃ iOrd : Ord k ⦄ ⦃ iLaw : IsLawfulOrd k ⦄ where

  -- What a single atom-exponent pair contributes to the exponent of c.
  term : k → k → Integer → Integer
  term c a i = if c == a then i else 0

  term-zero : (c a : k) → term c a 0 ≡ 0
  term-zero c a with c == a
  ... | True  = refl
  ... | False = refl

  term-add : (c a : k) (i j : Integer) → term c a (i + j) ≡ term c a i + term c a j
  term-add c a i j with c == a
  ... | True  = refl
  ... | False = refl

  term-negate : (c a : k) (i : Integer) → term c a (negate i) ≡ negate (term c a i)
  term-negate c a i with c == a
  ... | True  = refl
  ... | False = refl

  term-scale : (c a : k) (i n : Integer) → term c a (i * n) ≡ term c a i * n
  term-scale c a i n with c == a
  ... | True  = refl
  ... | False = sym (mulInteger-zeroˡ n)

  expo-one : (c : k) → expo c one ≡ 0
  expo-one c = refl

  expo-atom : (c a : k) → expo c (atom a) ≡ term c a 1
  expo-atom c a = addInteger-idʳ (term c a 1)

  -- Dropping a zero exponent does not change the meaning.
  expo-cons : (c a : k) (i : Integer) (u : NormUnit k)
    → expo c (cons a i u) ≡ term c a i + expo c u
  expo-cons c a i u with i == 0 in eq
  ... | False = refl
  ... | True  =
    sym (trans (cong (λ z → term c a z + expo c u) (equality i 0 eq))
          (trans (cong (_+ expo c u) (term-zero c a))
            (addInteger-idˡ (expo c u))))

  -- Multiplying units adds exponents.
  expo-mul : (c : k) (u v : NormUnit k) → expo c (u *: v) ≡ expo c u + expo c v
  expo-merge : (c : k) (x : k × Integer) (xs v : NormUnit k)
    → expo c (merge x xs v) ≡ expo c (x ∷ xs) + expo c v

  expo-mul c [] v = sym (addInteger-idˡ (expo c v))
  expo-mul c (x ∷ xs) v = expo-merge c x xs v

  expo-merge c x xs [] = sym (addInteger-idʳ (expo c (x ∷ xs)))
  expo-merge c (a , i) xs ((b , j) ∷ ys) with compare a b in eq
  ... | LT =
    trans (cong (term c a i +_) (expo-mul c xs ((b , j) ∷ ys)))
      (sym (addInteger-assoc (term c a i) (expo c xs) (expo c ((b , j) ∷ ys))))
  ... | GT =
    trans (cong (term c b j +_) (expo-merge c (a , i) xs ys))
      (swap (term c b j) (expo c ((a , i) ∷ xs)) (expo c ys))
  ... | EQ with refl ← equality a b (trans (compareEq a b) (cong (_== EQ) eq)) =
    trans (expo-cons c a (i + j) (xs *: ys))
      (trans (cong (term c a (i + j) +_) (expo-mul c xs ys))
        (trans (cong (_+ (expo c xs + expo c ys)) (term-add c a i j))
          (sym (interchange (term c a i) (expo c xs) (term c a j) (expo c ys)))))

  -- Inverting a unit negates exponents.
  expo-invert : (c : k) (u : NormUnit k) → expo c (invert u) ≡ negate (expo c u)
  expo-invert c [] = refl
  expo-invert c ((a , i) ∷ u) =
    trans (cong (_+ expo c (invert u)) (term-negate c a i))
      (trans (cong (negate (term c a i) +_) (expo-invert c u))
        (sym (negate-add (term c a i) (expo c u))))

  -- Dividing units subtracts exponents.
  expo-div : (c : k) (u v : NormUnit k) → expo c (u /: v) ≡ expo c u + negate (expo c v)
  expo-div c u v =
    trans (expo-mul c u (invert v)) (cong (expo c u +_) (expo-invert c v))

  -- A unit divided by itself is dimensionless.
  expo-div-self : (c : k) (u : NormUnit k) → expo c (u /: u) ≡ 0
  expo-div-self c u = trans (expo-div c u u) (n-n≡0-Integer (expo c u))

  -- Multiplication of units is commutative and associative in meaning.
  expo-mul-comm : (c : k) (u v : NormUnit k) → expo c (u *: v) ≡ expo c (v *: u)
  expo-mul-comm c u v =
    trans (expo-mul c u v)
      (trans (addInteger-comm (expo c u) (expo c v)) (sym (expo-mul c v u)))

  expo-mul-assoc : (c : k) (u v w : NormUnit k)
    → expo c ((u *: v) *: w) ≡ expo c (u *: (v *: w))
  expo-mul-assoc c u v w =
    trans (expo-mul c (u *: v) w)
      (trans (cong (_+ expo c w) (expo-mul c u v))
        (trans (addInteger-assoc (expo c u) (expo c v) (expo c w))
          (trans (cong (expo c u +_) (sym (expo-mul c v w)))
            (sym (expo-mul c u (v *: w))))))

  expo-scale : (c : k) (n : Integer) (u : NormUnit k) → expo c (scale n u) ≡ expo c u * n
  expo-scale c n [] = sym (mulInteger-zeroˡ n)
  expo-scale c n ((a , i) ∷ u) =
    trans (cong (_+ expo c (scale n u)) (term-scale c a i n))
      (trans (cong (term c a i * n +_) (expo-scale c n u))
        (sym (mulInteger-distributeʳ-addInteger n (term c a i) (expo c u))))

  -- Raising a unit to a power multiplies exponents.
  expo-pow : (c : k) (u : NormUnit k) (n : Integer) → expo c (u ^: n) ≡ expo c u * n
  expo-pow c u n with n == 0 in eq
  ... | False = expo-scale c n u
  ... | True  =
    sym (trans (cong (expo c u *_) (equality n 0 eq)) (mulInteger-zeroʳ (expo c u)))
