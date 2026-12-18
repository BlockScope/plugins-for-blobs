-- The other step of the unifier: when the exponent of a variable a does not
-- divide the rest, it substitutes a := β * r for a fresh variable β.
--
-- This is a change of variables that can be undone with β := a / r, so the
-- step neither loses solutions nor invents them. It holds for any r that
-- mentions neither a nor β, whatever rounding was used to compute it.
--
-- Nothing here is compiled to Haskell.
module UoM.NormalForm.Fresh where

open import Haskell.Prelude
open import Haskell.Law.Equality hiding (subst)
open import Haskell.Law.Eq
open import Haskell.Law.Ord
open import Haskell.Law.Num.Integer

open import UoM.NormalForm
open import UoM.NormalForm.Laws
open import UoM.NormalForm.Canonical
open import UoM.NormalForm.Solve

module _ {k : Set} ⦃ iOrd : Ord k ⦄ ⦃ iLaw : IsLawfulOrd k ⦄ where

  term-same : (c : k) (n : Integer) → term c c n ≡ n
  term-same c n = cong (λ z → if z then n else 0) (eqReflexivity c)

  term-diff : (c a : k) (n : Integer) → (c == a) ≡ False → term c a n ≡ 0
  term-diff c a n e = cong (λ z → if z then n else 0) e

  expo-leftover : (c a : k) (u : NormUnit k)
    → expo c (leftover a u) ≡ (if c == a then 0 else expo c u)
  expo-leftover c a u with c == a in e
  ... | False = expo-leftover-other c a u e
  ... | True with refl ← equality c a e = expo-leftover-same c u

  -- The meaning of substitution: a's exponent is spent on copies of v.
  expo-subst : (c a : k) (v u : NormUnit k)
    → expo c (subst a v u) ≡ expo c v * expo a u + (if c == a then 0 else expo c u)
  expo-subst c a v u =
    trans (expo-mul c (v ^: expo a u) (leftover a u))
      (trans (cong (_+ expo c (leftover a u)) (expo-pow c v (expo a u)))
        (cong (expo c v * expo a u +_) (expo-leftover c a u)))

  module _ (a β : k) (r u : NormUnit k)
           (a≠β : (a == β) ≡ False)
           (ar : expo a r ≡ 0) (βr : expo β r ≡ 0) (βu : expo β u ≡ 0) where

    private
      i : Integer
      i = expo a u

      -- What a is replaced by, and what β is replaced by to undo it.
      v w u' : NormUnit k
      v = atom β *: r
      w = atom a /: r
      u' = subst a v u

      β≠a : (β == a) ≡ False
      β≠a = trans (eqSymmetry β a) a≠β

      expo-v : (c : k) → expo c v ≡ term c β 1 + expo c r
      expo-v c = trans (expo-mul c (atom β) r) (cong (_+ expo c r) (expo-atom c β))

      expo-w : (c : k) → expo c w ≡ term c a 1 + negate (expo c r)
      expo-w c =
        trans (expo-div c (atom a) r) (cong (_+ negate (expo c r)) (expo-atom c a))

      -- The fresh variable takes over the exponent of a.
      expo-β-u' : expo β u' ≡ i
      expo-β-u' =
        trans (expo-subst β a v u)
          (trans (cong (λ z → expo β v * i + (if z then 0 else expo β u)) β≠a)
            (trans (cong (expo β v * i +_) βu)
              (trans (addInteger-idʳ (expo β v * i))
                (trans (cong (_* i)
                         (trans (expo-v β)
                           (trans (cong (_+ expo β r) (term-same β 1))
                             (cong (1 +_) βr))))
                  (mulInteger-idˡ i)))))

      step : (c : k)
        → expo c (subst β w u') ≡ expo c w * i + (if c == β then 0 else expo c u')
      step c =
        trans (expo-subst c β w u')
          (cong (λ z → expo c w * z + (if c == β then 0 else expo c u')) expo-β-u')

    -- Substituting a := β * r and then β := a / r gives back the unit.
    fresh-invertible : (c : k) → expo c (subst β w u') ≡ expo c u
    fresh-invertible c with c == β in eβ | c == a in ea
    ... | True | _ with refl ← equality c β eβ =
      trans (step c)
        (trans (cong (λ z → expo c w * i + (if z then 0 else expo c u')) eβ)
          (trans (addInteger-idʳ (expo c w * i))
            (trans (cong (_* i)
                     (trans (expo-w c)
                       (trans (cong (_+ negate (expo c r)) (term-diff c a 1 β≠a))
                         (cong (λ z → 0 + negate z) βr))))
              (trans (mulInteger-zeroˡ i) (sym βu)))))
    ... | False | True with refl ← equality c a ea =
      trans (step c)
        (trans (cong (λ z → expo c w * i + (if z then 0 else expo c u')) eβ)
          (trans (cong (_+ expo c u')
                   (trans (cong (_* i)
                            (trans (expo-w c)
                              (trans (cong (_+ negate (expo c r)) (term-same c 1))
                                (cong (λ z → 1 + negate z) ar))))
                     (mulInteger-idˡ i)))
            (trans (cong (i +_)
                     (trans (expo-subst c c v u)
                       (trans (cong (λ z → expo c v * i + (if z then 0 else expo c u))
                                (eqReflexivity c))
                         (trans (addInteger-idʳ (expo c v * i))
                           (trans (cong (_* i)
                                    (trans (expo-v c)
                                      (trans (cong (_+ expo c r) (term-diff c β 1 a≠β))
                                        (cong (0 +_) ar))))
                             (mulInteger-zeroˡ i))))))
              (addInteger-idʳ i))))
    ... | False | False =
      trans (step c)
        (trans (cong (λ z → expo c w * i + (if z then 0 else expo c u')) eβ)
          (trans (cong (_+ expo c u')
                   (cong (_* i)
                     (trans (expo-w c)
                       (trans (cong (_+ negate q) (term-diff c a 1 ea))
                         (addInteger-idˡ (negate q))))))
            (trans (cong (negate q * i +_)
                     (trans (expo-subst c a v u)
                       (trans (cong (λ z → expo c v * i + (if z then 0 else expo c u)) ea)
                         (cong (λ z → z * i + expo c u)
                           (trans (expo-v c)
                             (trans (cong (_+ q) (term-diff c β 1 eβ))
                               (addInteger-idˡ q)))))))
              (trans (sym (addInteger-assoc (negate q * i) (q * i) (expo c u)))
                (trans (cong (_+ expo c u)
                         (trans (sym (mulInteger-distributeʳ-addInteger i (negate q) q))
                           (trans (cong (_* i) (negate-invˡ q)) (mulInteger-zeroˡ i))))
                  (addInteger-idˡ (expo c u)))))))
      where
        q : Integer
        q = expo c r
