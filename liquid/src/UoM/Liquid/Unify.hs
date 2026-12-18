{-@ LIQUID "--reflection" @-}
{-@ LIQUID "--ple" @-}

-- | The decisions of the unifier, as a pure function checked by
-- LiquidHaskell. Given a unit u to be made dimensionless, 'decide' says what
-- to do next, and its type guarantees that what it says is right.
--
-- The unifier itself, in "Data.UnitsOfMeasure.Unsafe.Unify" of uom-quantity,
-- carries out these decisions in GHC's typechecker monad. It supplies the
-- things that only GHC knows: what kind of thing an atom is, which variables
-- may be solved for, fresh variables, and whether a type family reduces.
module UoM.Liquid.Unify
    ( Kind(..)
    , Step(..)
    , decide
    , resume
    , stepOk
    ) where

import Data.List (sortOn)
import UoM.Liquid.NormalForm
import UoM.Liquid.NormalForm.Theorems

-- | What kind of thing an atom is.
data Kind
    = Literal
    -- ^ A base unit that is a literal, such as kg.
    | Base
    -- ^ A base unit that is not a literal.
    | Var
    -- ^ A variable.
    | Fam
    -- ^ A type family application that is stuck.

-- | What the unifier should do next with a unit u.
data Step k
    = Won
    -- ^ The unit is dimensionless, there is nothing left to do.
    | Lost
    -- ^ The unit is made only of literal base units, so can never be
    -- dimensionless.
    | Stuck
    -- ^ No progress can be made.
    | Solve k (NormUnit k)
    -- ^ Substituting the unit for the variable makes u dimensionless.
    | Fresh k (NormUnit k)
    -- ^ Substitute b * r for the variable a, for a fresh variable b, where
    -- these are a and r, and carry on with the result.
    | Family k [(k, Integer)]
    -- ^ Try to reduce this type family application. If it reduces, substitute
    -- the result for it and carry on. If not, 'resume' with the list.

-- | What a step promises about the unit it was decided for.
{-@ reflect stepOk @-}
stepOk :: Ord k => NormUnit k -> Step k -> Bool
stepOk u Won = isOne u
stepOk u Lost = not (isOne u)
stepOk u (Solve a r) = isOne (subst a r u) && expo a r == 0
stepOk u (Fresh a r) =
    if expo a u /= 0
        then r == divideExponents (negate (expo a u)) (leftover a u)
        else False
stepOk _ Stuck = True
stepOk _ Family{} = True

-- | Use a proof without evaluating it.
{-@ withProof :: x:a -> b -> {v:a | v == x} @-}
withProof :: a -> b -> a
withProof x _ = x

isLiteral :: Kind -> Bool
isLiteral Literal = True
isLiteral _ = False

isBase :: Kind -> Bool
isBase Literal = True
isBase Base = True
isBase _ = False

-- | The atoms of a unit in order of ascending absolute exponent.
ascending :: NormUnit k -> [(k, Integer)]
ascending u = sortOn (abs . snd) (toList u)

-- | Decide what to do with a unit, given the kind of each atom and which
-- variables may be solved for.
{-@ decide :: (k -> Kind) -> (k -> Bool) -> u:NormUnit k -> {s:Step k | stepOk u s} @-}
decide :: Ord k => (k -> Kind) -> (k -> Bool) -> NormUnit k -> Step k
decide kind touchable u
    | isOne u = Won
    | all (isLiteral . kind . fst) (toList u) = Lost
    | otherwise = resume kind touchable u (ascending u)

-- | Look for something to do among the atoms not yet considered.
{-@ resume :: (k -> Kind) -> (k -> Bool) -> u:NormUnit k -> xs:[(k, Integer)]
           -> {s:Step k | stepOk u s} / [len xs, 0] @-}
resume
    :: Ord k
    => (k -> Kind) -> (k -> Bool) -> NormUnit k -> [(k, Integer)] -> Step k
resume _ _ _ [] = Stuck
resume kind touchable u ((a, _) : xs) =
    case kind a of
        Var | touchable a -> solveOrFresh kind touchable u a xs
        Fam -> Family a xs
        _ -> resume kind touchable u xs

-- | What to do with a variable that may be solved for, given the atoms not
-- yet considered.
{-@ solveOrFresh :: (k -> Kind) -> (k -> Bool) -> u:NormUnit k -> k
                 -> xs:[(k, Integer)]
                 -> {s:Step k | stepOk u s} / [len xs, 1] @-}
solveOrFresh
    :: Ord k
    => (k -> Kind) -> (k -> Bool) -> NormUnit k -> k -> [(k, Integer)] -> Step k
solveOrFresh kind touchable u a xs =
    case solve a u of
        -- The exponent of the variable divides all the others.
        Just r ->
            Solve a r
                `withProof` isOneComplete (subst a r u) (solveSound a u r)
                `withProof` solveOccurs a u r
        Nothing
            | expo a u /= 0 && not (all (isBase . kind . fst) xs) ->
                Fresh a (divideExponents (negate (expo a u)) (leftover a u))
            | otherwise -> resume kind touchable u xs
