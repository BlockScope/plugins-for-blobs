-- Quantities indexed by an erased unit. agda2hs drops the index, so the
-- generated Haskell is a plain newtype over the carrier.
module UoM.Quantity where

open import Haskell.Prelude
open import UoM.Unit

record Quantity (a : Set) (@0 u : Unit) : Set where
  no-eta-equality; pattern
  constructor MkQuantity
  field
    unQuantity : a
open Quantity public
{-# COMPILE AGDA2HS Quantity newtype deriving (Show, Eq, Ord) #-}

infixl 6 _+:_
infixl 7 _*:_ _/:_

-- A dimensionless quantity.
scalar : a → Quantity a one
scalar x = MkQuantity x
{-# COMPILE AGDA2HS scalar #-}

_+:_ : ⦃ Num a ⦄ → {@0 u : Unit} → Quantity a u → Quantity a u → Quantity a u
MkQuantity x +: MkQuantity y = MkQuantity (x + y)
{-# COMPILE AGDA2HS _+:_ #-}

_*:_ : ⦃ Num a ⦄ → {@0 u v : Unit} → Quantity a u → Quantity a v → Quantity a (u *U v)
MkQuantity x *: MkQuantity y = MkQuantity (x * y)
{-# COMPILE AGDA2HS _*:_ #-}

_/:_ : ⦃ Fractional a ⦄ → {@0 u v : Unit} → Quantity a u → Quantity a v → Quantity a (u /U v)
MkQuantity x /: MkQuantity y = MkQuantity (x / y)
{-# COMPILE AGDA2HS _/:_ #-}

-- Change the unit index along a proof that the units are equal. The proof is
-- erased, so this compiles to the identity.
cast : {@0 u v : Unit} → @0 u ≡ v → Quantity a u → Quantity a v
cast _ (MkQuantity x) = MkQuantity x
{-# COMPILE AGDA2HS cast #-}
