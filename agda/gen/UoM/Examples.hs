module UoM.Examples
  (myMass, gravityOnEarth, forceOnGround, foo)
where

import UoM.Quantity (Quantity(MkQuantity), cast, (*:), (+:))

myMass :: Quantity Double
myMass = MkQuantity 65.0

gravityOnEarth :: Quantity Double
gravityOnEarth = MkQuantity 9.808

forceOnGround :: Quantity Double
forceOnGround = gravityOnEarth *: myMass

foo :: Num a => Quantity a -> Quantity a -> Quantity a
foo x y = (x *: y) +: cast (y *: x)

