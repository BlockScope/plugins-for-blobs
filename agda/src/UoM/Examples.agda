-- A few of the examples from uom/examples/Examples.hs, checked by Agda.
module UoM.Examples where

open import Haskell.Prelude
open import UoM.Unit
open import UoM.Quantity

myMass : Quantity Double kilogram
myMass = MkQuantity 65.0
{-# COMPILE AGDA2HS myMass #-}

gravityOnEarth : Quantity Double (metre /U (second *U second))
gravityOnEarth = MkQuantity 9.808
{-# COMPILE AGDA2HS gravityOnEarth #-}

-- Closed units compute, so N = (m/s^2) * kg holds by normalisation with no
-- proof needed.
forceOnGround : Quantity Double newton
forceOnGround = gravityOnEarth *: myMass
{-# COMPILE AGDA2HS forceOnGround #-}

-- For unit variables it does not compute: u * v and v * u are different
-- normal forms, so the second summand has to be cast along *U-comm. The
-- uom-plugin solves this constraint without being asked.
foo : ⦃ Num a ⦄ → {@0 u v : Unit} → Quantity a u → Quantity a v → Quantity a (u *U v)
foo {u = u} {v = v} x y = (x *: y) +: cast (*U-comm v u) (y *: x)
{-# COMPILE AGDA2HS foo #-}
