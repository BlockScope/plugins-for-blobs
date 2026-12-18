-- The solving step of the unifier is correct: if `solve a u` returns a unit
-- r, then substituting r for the atom a in u gives the dimensionless unit,
-- and a does not occur in r.
--
-- Nothing here is compiled to Haskell.
module UoM.NormalForm.Solve where

open import Haskell.Prelude
open import Haskell.Law.Bool
open import Haskell.Law.Equality hiding (subst)
open import Haskell.Law.Eq
open import Haskell.Law.Ord
open import Haskell.Law.Num.Integer

open import UoM.NormalForm
open import UoM.NormalForm.Laws
open import UoM.NormalForm.Canonical

-- No zero divisors.
mul-zero : (x d : Integer) → (d == 0) ≡ False → x * d ≡ 0 → x ≡ 0
mul-zero x d zd h with x == 0 in e
... | True  = equality x 0 e
... | False = true≢false (trans (sym (equality' (x * d) 0 h)) (mul-nonzero x d e zd))

module _ {k : Set} ⦃ iOrd : Ord k ⦄ ⦃ iLaw : IsLawfulOrd k ⦄ where

  ----------------------------------------------------------------------
  -- leftover

  -- The dropped atom has exponent zero in what is left.
  expo-leftover-same : (a : k) (u : NormUnit k) → expo a (leftover a u) ≡ 0
  expo-leftover-same a [] = refl
  expo-leftover-same a ((b , i) ∷ u) with a == b in e
  ... | True  = expo-leftover-same a u
  ... | False =
    trans (cong (λ z → (if z then i else 0) + expo a (leftover a u)) e)
      (trans (addInteger-idˡ (expo a (leftover a u))) (expo-leftover-same a u))

  -- Every other atom keeps its exponent.
  expo-leftover-other : (c a : k) (u : NormUnit k) → (c == a) ≡ False
    → expo c (leftover a u) ≡ expo c u
  expo-leftover-other c a [] _ = refl
  expo-leftover-other c a ((b , i) ∷ u) ne with a == b in e
  ... | False = cong (term c b i +_) (expo-leftover-other c a u ne)
  ... | True with refl ← equality a b e =
    trans (expo-leftover-other c a u ne)
      (trans (sym (addInteger-idˡ (expo c u)))
        (cong (λ z → (if z then i else 0) + expo c u) (sym ne)))

  below-leftover : (c a : k) (u : NormUnit k) → Below c u → Below c (leftover a u)
  below-leftover c a [] _ = tt
  below-leftover c a ((b , i) ∷ u) (p , r) with a == b
  ... | True  = below-leftover c a u r
  ... | False = p , below-leftover c a u r

  normal-leftover : (a : k) (u : NormUnit k) → Normal u → Normal (leftover a u)
  normal-leftover a [] _ = tt
  normal-leftover a ((b , i) ∷ u) (z , (r , n)) with a == b
  ... | True  = normal-leftover a u n
  ... | False = z , (below-leftover b a u r , normal-leftover a u n)

  ----------------------------------------------------------------------
  -- Exact division

  -- Multiplying the quotient back gives the original unit.
  divideBy-sound : (d : Integer) (u r : NormUnit k) → divideBy d u ≡ Just r
    → (c : k) → expo c r * d ≡ expo c u
  divideBy-sound d [] r refl c = mulInteger-zeroˡ d
  divideBy-sound d ((b , j) ∷ u) r h c
    with quot j d * d == j in e | divideBy d u in e'
  ... | True | Just r' with refl ← h =
    trans (mulInteger-distributeʳ-addInteger d (term c b (quot j d)) (expo c r'))
      (trans (cong (_+ expo c r' * d)
               (trans (sym (term-scale c b (quot j d) d))
                 (cong (term c b) (equality (quot j d * d) j e))))
        (cong (term c b j +_) (divideBy-sound d u r' e' c)))

  below-divideBy : (c : k) (d : Integer) (u r : NormUnit k) → divideBy d u ≡ Just r
    → Below c u → Below c r
  below-divideBy c d [] r refl _ = tt
  below-divideBy c d ((b , j) ∷ u) r h (p , q)
    with quot j d * d == j | divideBy d u in e'
  ... | True | Just r' with refl ← h = p , below-divideBy c d u r' e' q

  normal-divideBy : (d : Integer) (u r : NormUnit k) → divideBy d u ≡ Just r
    → Normal u → Normal r
  normal-divideBy d [] r refl _ = tt
  normal-divideBy d ((b , j) ∷ u) r h (z , (p , n))
    with quot j d * d == j in e | divideBy d u in e'
  ... | True | Just r' with refl ← h =
    quot-nonzero , (below-divideBy b d u r' e' p , normal-divideBy d u r' e' n)
    where
      -- If the quotient were zero then so would be the exponent it came from.
      quot-nonzero : (quot j d == 0) ≡ False
      quot-nonzero with quot j d == 0 in zq
      ... | False = refl
      ... | True  =
        true≢false (trans (sym (equality' j 0
          (trans (sym (equality (quot j d * d) j e))
            (trans (cong (_* d) (equality (quot j d) 0 zq)) (mulInteger-zeroˡ d))))) z)

  ----------------------------------------------------------------------
  -- The solving step

  -- A solution does not mention the atom that was solved for.
  solve-occurs : (a : k) (u r : NormUnit k) → solve a u ≡ Just r → expo a r ≡ 0
  solve-occurs a u r h with negate (expo a u) == 0 in zd
  ... | False =
    mul-zero (expo a r) (negate (expo a u)) zd
      (trans (divideBy-sound (negate (expo a u)) (leftover a u) r h a)
        (expo-leftover-same a u))

  -- Substituting a solution for its atom makes every exponent zero.
  solve-sound : (a : k) (u r : NormUnit k) → solve a u ≡ Just r
    → (c : k) → expo c (subst a r u) ≡ 0
  solve-sound a u r h c with negate (expo a u) == 0 in zd
  ... | False =
    trans (expo-mul c (r ^: expo a u) (leftover a u))
      (trans (cong (_+ expo c (leftover a u)) (expo-pow c r (expo a u)))
        (trans (cong (expo c r * expo a u +_)
                 (sym (divideBy-sound (negate (expo a u)) (leftover a u) r h c)))
          (trans (sym (mulInteger-distributeˡ-addInteger (expo c r) (expo a u) (negate (expo a u))))
            (trans (cong (expo c r *_) (n-n≡0-Integer (expo a u)))
              (mulInteger-zeroʳ (expo c r))))))

  normal-solve : (a : k) (u r : NormUnit k) → solve a u ≡ Just r → Normal u → Normal r
  normal-solve a u r h n with negate (expo a u) == 0
  ... | False =
    normal-divideBy (negate (expo a u)) (leftover a u) r h (normal-leftover a u n)

  normal-subst : (a : k) (v u : NormUnit k) → Normal v → Normal u → Normal (subst a v u)
  normal-subst a v u nv nu =
    normal-mul (v ^: expo a u) (leftover a u)
      (normal-pow v (expo a u) nv) (normal-leftover a u nu)

  -- So on a normal form the unifier's next test, isOne, succeeds.
  solve-wins : (a : k) (u r : NormUnit k) → Normal u → solve a u ≡ Just r
    → isOne (subst a r u) ≡ True
  solve-wins a u r n h =
    isOne-complete (subst a r u)
      (normal-subst a r u (normal-solve a u r h n) n)
      (solve-sound a u r h)
