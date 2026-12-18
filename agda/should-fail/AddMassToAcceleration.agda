-- This module must NOT typecheck: it adds kg to m/s^2.
module AddMassToAcceleration where

open import Haskell.Prelude
open import UoM.Unit
open import UoM.Quantity
open import UoM.Examples

bad : Quantity Double kilogram
bad = myMass +: gravityOnEarth
