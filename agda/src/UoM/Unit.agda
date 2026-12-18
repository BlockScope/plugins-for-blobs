-- Units of measure as exponent vectors over the base units m, kg and s.
--
-- Nothing in this module is compiled to Haskell. Units only ever appear in
-- erased (@0) positions, so they exist for Agda's typechecker alone.
module UoM.Unit where

open import Haskell.Prelude
open import Haskell.Law.Equality using (cong; sym; trans)
open import Haskell.Law.Num.Integer using (addInteger-comm)

record Unit : Set where
  constructor MkUnit
  field
    metres    : Integer
    kilograms : Integer
    seconds   : Integer
open Unit public

one : Unit
one = MkUnit 0 0 0

infixl 7 _*U_ _/U_

_*U_ : Unit → Unit → Unit
u *U v = MkUnit (metres u + metres v) (kilograms u + kilograms v) (seconds u + seconds v)

recipU : Unit → Unit
recipU u = MkUnit (negate (metres u)) (negate (kilograms u)) (negate (seconds u))

_/U_ : Unit → Unit → Unit
u /U v = u *U recipU v

metre kilogram second newton : Unit
metre    = MkUnit 1 0 0
kilogram = MkUnit 0 1 0
second   = MkUnit 0 0 1
newton   = kilogram *U metre /U (second *U second)

-- The one law the polymorphic example needs. Agda has no abelian group
-- unification, so this has to be proven and then applied by hand.
*U-comm : (u v : Unit) → u *U v ≡ v *U u
*U-comm (MkUnit a b c) (MkUnit d e f) =
  trans (cong (λ x → MkUnit x (b + e) (c + f)) (addInteger-comm a d))
    (trans (cong (λ y → MkUnit (d + a) y (c + f)) (addInteger-comm b e))
      (cong (λ z → MkUnit (d + a) (e + b) z) (addInteger-comm c f)))
