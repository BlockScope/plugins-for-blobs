module Main (main) where

import UoM.Examples (foo, forceOnGround, gravityOnEarth, myMass)

main :: IO ()
main = do
    putStrLn $ "myMass         = " ++ show myMass
    putStrLn $ "gravityOnEarth = " ++ show gravityOnEarth
    putStrLn $ "forceOnGround  = " ++ show forceOnGround
    putStrLn $ "foo mass g     = " ++ show (foo myMass gravityOnEarth)
