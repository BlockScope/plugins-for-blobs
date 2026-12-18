{-# LANGUAGE CPP #-}
{-# LANGUAGE TupleSections #-}

module Data.UnitsOfMeasure.Unsafe.NormalForm
    ( Atom(..)
    , BaseUnit
    , NormUnit
    -- * Constructors
    , one
    , varUnit
    , baseUnit
    , famUnit
    , mkNormUnit

    -- * Algebraic operations
    , (*:)
    , (/:)
    , (^:)
    , invert

    -- * Predicates
    , isOne
    , isConstant
    , maybeConstant
    , isBase
    , divisible
    , occurs

    -- * Destructors
    , ascending
    , leftover
    , divideExponents
    , substUnit
    , solveFor
    , variables

    -- * Deciding what the unifier does next
    , Step(..)
    , Resume
    , decide
    , resume
    , substFam
    ) where

#if __GLASGOW_HASKELL__ >= 804
import Prelude hiding ((<>))
#endif
import GHC.Corroborate
    ( (<>), Type, TyCon, TyVar, Outputable, FastString
    , ppr, text, fsLit, isStrLitTy, thenCmp, elemVarSet
    )
import GHC.Corroborate.Compare (cmpType, cmpTypes, cmpTyCon)
import GHC.Corroborate.Shim (tyVarsOfType, tyVarsOfTypes)

import qualified Data.Map as Map (fromList, map)
import Data.List (sortOn)
import Data.Maybe (isJust)

-- The normal form verified with LiquidHaskell.
import qualified UoM.Liquid.NormalForm as NF
import qualified UoM.Liquid.Unify as U

-- | Base units are just represented as strings, for simplicity
type BaseUnit = FastString

-- | An atom in the normal form is either a base unit, a variable or a
-- stuck type family application (but not one of the built-in type
-- families that correspond to group operations).
data Atom = BaseAtom Type | VarAtom TyVar | FamAtom TyCon [Type]

-- The proofs about the normal form need equality to agree with the ordering.
instance Eq Atom where
    a == b = compare a b == EQ

-- TODO: using cmpTypes here probably isn't ideal, but does it matter?
instance Ord Atom where
    compare (BaseAtom x) (BaseAtom y) = cmpType x y
    compare (BaseAtom _) _ = LT
    compare (VarAtom _) (BaseAtom _) = GT
    compare (VarAtom a) (VarAtom  b) = compare a b
    compare (VarAtom _) (FamAtom _ _) = LT

    compare (FamAtom f tys) (FamAtom f' tys') =
        cmpTyCon f f' `thenCmp` cmpTypes tys tys'

    compare (FamAtom _ _) _ = GT

instance Outputable Atom where
    ppr (BaseAtom b) = ppr b
    ppr (VarAtom v) = ppr v
    ppr (FamAtom tc tys) = ppr tc <> text " " <> ppr tys

-- | A unit normal form is a signed multiset of atoms; we maintain the
-- invariant that it is strictly sorted by atom and does not contain any zero
-- exponents. The algebraic operations come from "UoM.Liquid.NormalForm",
-- where LiquidHaskell checks that they preserve that invariant.
newtype NormUnit = NormUnit { _NormUnit :: NF.NormUnit Atom } deriving Eq

-- | The atoms of a unit with their exponents, in ascending order of atom.
toList :: NormUnit -> [(Atom, Integer)]
toList = NF.toList . _NormUnit

instance Outputable NormUnit where
    ppr = ppr . Map.map (fsLit . show) . Map.fromList . toList

-- | The group identity, representing the dimensionless unit
-- >>> showSDocUnsafe $ ppr one
-- "[]"
one :: NormUnit
one = NormUnit NF.one

-- | Construct a normalised unit from an atom
atom :: Atom -> NormUnit
atom = NormUnit . NF.atom

-- | Construct a normalised unit from a single variable
varUnit :: TyVar -> NormUnit
varUnit = atom . VarAtom

-- | Construct a normalised unit from a single base unit
baseUnit :: Type -> NormUnit
baseUnit = atom . BaseAtom

-- | Construct a normalised unit from a stuck type family application:
-- this must not be one of the built-in type families!
famUnit :: TyCon -> [Type] -> NormUnit
famUnit tc = atom . FamAtom tc

-- | Construct a normalised unit from a list of atom-exponent pairs, as the
-- product of each atom raised to its exponent
mkNormUnit :: [(Atom, Integer)] -> NormUnit
mkNormUnit = NormUnit . NF.fromList

-- | Multiplication of normalised units
(*:) :: NormUnit -> NormUnit -> NormUnit
u *: v = NormUnit $ NF.mul (_NormUnit u) (_NormUnit v)

-- | Division of normalised units
(/:) :: NormUnit -> NormUnit -> NormUnit
u /: v = NormUnit $ NF.divU (_NormUnit u) (_NormUnit v)

-- | Expontentiation of normalised units
(^:) :: NormUnit -> Integer -> NormUnit
u ^: n = NormUnit $ NF.pow (_NormUnit u) n

infixl 7 *:, /:
infixr 8 ^:

-- | Invert a normalised unit
-- >>> one == invert one
-- True
invert :: NormUnit -> NormUnit
invert = NormUnit . NF.invert . _NormUnit

-- | Test whether a unit is dimensionless
-- >>> isOne one
-- True
isOne :: NormUnit -> Bool
isOne = NF.isOne . _NormUnit

-- | Test whether a unit is constant (contains only base literals)
isConstant :: NormUnit -> Bool
isConstant = all (isBaseLiteral . fst) . toList

-- | Extract the base units if a unit is constant
maybeConstant :: NormUnit -> Maybe [(BaseUnit, Integer)]
maybeConstant = mapM getBase . toList
    where
        getBase (BaseAtom ty, i) = (, i) <$> isStrLitTy ty
        getBase _ = Nothing

-- | Test whether an atom is a base unit (but not necessarily a
-- *literal*, e.g. it could be @Base b@ for some variable @b@)
isBase :: Atom -> Bool
isBase (BaseAtom _) = True
isBase _ = False

-- | Test whether an atom is a literal base unit
isBaseLiteral :: Atom -> Bool
isBaseLiteral (BaseAtom ty) = isJust $ isStrLitTy ty
isBaseLiteral _ = False

-- | Test whether all exponents in a unit are divisble by an integer
divisible :: Integer -> NormUnit -> Bool
divisible i = NF.divisible i . _NormUnit

-- | Test whether a type variable occurs in a unit (possibly under a
-- type family application)
occurs :: TyVar -> NormUnit -> Bool
occurs a = any (occursAtom . fst) . toList
    where
        occursAtom (BaseAtom ty) = elemVarSet a $ tyVarsOfType ty
        occursAtom (VarAtom b) = a == b
        occursAtom (FamAtom _ tys) = elemVarSet a $ tyVarsOfTypes tys

-- | View a unit as a list of atoms in order of ascending absolute exponent
ascending :: NormUnit -> [(Atom, Integer)]
ascending = sortOn (abs . snd) . toList

-- | Drop a variable from a unit
leftover :: TyVar -> NormUnit -> NormUnit
leftover a = NormUnit . NF.leftover (VarAtom a) . _NormUnit

-- | Divide all the exponents in a unit by an integer
divideExponents :: Integer -> NormUnit -> NormUnit
divideExponents i = NormUnit . NF.divideExponents i . _NormUnit

-- | Substitute the first unit for the variable in the second unit
substUnit :: TyVar -> NormUnit -> NormUnit -> NormUnit
substUnit a v u = NormUnit $ NF.subst (VarAtom a) (_NormUnit v) (_NormUnit u)

-- | Solve the equation @u ~ One@ for a variable. This succeeds when the
-- exponent of the variable divides all the other exponents, giving the unit
-- that makes @u@ dimensionless when substituted for the variable. That it
-- does is checked by LiquidHaskell in "UoM.Liquid.NormalForm.Theorems".
solveFor :: TyVar -> NormUnit -> Maybe NormUnit
solveFor a = fmap NormUnit . NF.solve (VarAtom a) . _NormUnit

-- | The type variables that are atoms of a unit
variables :: NormUnit -> [TyVar]
variables u = [a | (VarAtom a, _) <- toList u]

-- | What the unifier should do next with a unit that is to be made
-- dimensionless. This is "UoM.Liquid.Unify"'s @Step@, which is checked by
-- LiquidHaskell, with GHC's types for the atoms.
data Step
    = Won
    -- ^ The unit is dimensionless.
    | Lost
    -- ^ The unit is made only of literal base units.
    | Stuck
    -- ^ No progress can be made.
    | Solve TyVar NormUnit
    -- ^ Substituting the unit for the variable makes the unit dimensionless.
    | Fresh TyVar NormUnit
    -- ^ For this variable @a@ and unit @r@, substitute @b *: r@ for @a@ with
    -- @b@ a fresh variable, and carry on with the result.
    | Family TyCon [Type] Resume
    -- ^ Try to reduce this type family application. If it reduces, substitute
    -- the result for it and carry on, otherwise 'resume'.

-- | Where to pick up from when a type family application does not reduce
newtype Resume = Resume [(Atom, Integer)]

-- | Decide what to do with a unit, given which type variables may be solved
-- for.
decide :: (TyVar -> Bool) -> NormUnit -> Step
decide touchable =
    fromStep . U.decide kindOf (touchableAtom touchable) . _NormUnit

-- | Decide what to do with a unit after a type family application did not
-- reduce.
resume :: (TyVar -> Bool) -> NormUnit -> Resume -> Step
resume touchable u (Resume xs) =
    fromStep $ U.resume kindOf (touchableAtom touchable) (_NormUnit u) xs

kindOf :: Atom -> U.Kind
kindOf a@(BaseAtom _) = if isBaseLiteral a then U.Literal else U.Base
kindOf (VarAtom _) = U.Var
kindOf (FamAtom _ _) = U.Fam

touchableAtom :: (TyVar -> Bool) -> Atom -> Bool
touchableAtom touchable (VarAtom a) = touchable a
touchableAtom _ _ = False

fromStep :: U.Step Atom -> Step
fromStep U.Won = Won
fromStep U.Lost = Lost
fromStep U.Stuck = Stuck
fromStep (U.Solve (VarAtom a) r) = Solve a (NormUnit r)
fromStep (U.Fresh (VarAtom a) r) = Fresh a (NormUnit r)
fromStep (U.Family (FamAtom f tys) xs) = Family f tys (Resume xs)
-- Only variables are solved for and only type families are reduced, going by
-- kindOf, so these do not arise.
fromStep (U.Solve _ _) = Stuck
fromStep (U.Fresh _ _) = Stuck
fromStep (U.Family _ _) = Stuck

-- | Substitute the first unit for the stuck type family application in the
-- second unit
substFam :: TyCon -> [Type] -> NormUnit -> NormUnit -> NormUnit
substFam f tys v u =
    NormUnit $ NF.subst (FamAtom f tys) (_NormUnit v) (_NormUnit u)

-- $setup
-- >>> import GHC.Corroborate (showSDocUnsafe, ppr)
