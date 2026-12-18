module UoM.Quantity
  (Quantity(..), scalar, (+:), (*:), (/:), cast)
where

newtype Quantity a = MkQuantity{unQuantity :: a}
                       deriving (Show, Eq, Ord)

scalar :: a -> Quantity a
scalar x = MkQuantity x

infixl 6 +:
(+:) :: Num a => Quantity a -> Quantity a -> Quantity a
MkQuantity x +: MkQuantity y = MkQuantity (x + y)

infixl 7 *:
(*:) :: Num a => Quantity a -> Quantity a -> Quantity a
MkQuantity x *: MkQuantity y = MkQuantity (x * y)

infixl 7 /:
(/:) :: Fractional a => Quantity a -> Quantity a -> Quantity a
MkQuantity x /: MkQuantity y = MkQuantity (x / y)

cast :: Quantity a -> Quantity a
cast (MkQuantity x) = MkQuantity x

