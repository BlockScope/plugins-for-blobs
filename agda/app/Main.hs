module Main (main) where

import UoM.Examples (foo, forceOnGround, gravityOnEarth, myMass)
import UoM.NormalForm (NormUnit, atom, isOne, (*:), (/:), (^:))

-- The verified normal form, with strings for atoms.
newton, accelTimesMass :: NormUnit String
newton = atom "kg" *: atom "m" /: atom "s" ^: 2
accelTimesMass = (atom "m" /: (atom "s" *: atom "s")) *: atom "kg"

main :: IO ()
main = do
    putStrLn $ "myMass         = " ++ show myMass
    putStrLn $ "gravityOnEarth = " ++ show gravityOnEarth
    putStrLn $ "forceOnGround  = " ++ show forceOnGround
    putStrLn $ "foo mass g     = " ++ show (foo myMass gravityOnEarth)
    putStrLn $ "N              = " ++ show newton
    putStrLn $ "(m/s^2) * kg   = " ++ show accelTimesMass
    putStrLn $ "N / ((m/s^2) * kg) is one: " ++ show (isOne (newton /: accelTimesMass))
    putStrLn $ "N / m is one: " ++ show (isOne (newton /: atom "m"))
