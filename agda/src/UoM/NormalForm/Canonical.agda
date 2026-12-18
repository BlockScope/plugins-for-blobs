-- The invariant of unit normal forms and why it matters: for units that are
-- strictly sorted by atom and have no zero exponents, `isOne (u /: v)`
-- decides whether u and v mean the same unit.
--
-- Nothing here is compiled to Haskell.
module UoM.NormalForm.Canonical where

open import Haskell.Prelude
open import Agda.Builtin.Int using (pos; negsuc)
open import Agda.Builtin.Nat using (zero; suc)
open import Haskell.Law.Bool
open import Haskell.Law.Equality
open import Haskell.Law.Eq
open import Haskell.Law.Ord
open import Haskell.Law.Num.Integer

open import UoM.NormalForm
open import UoM.NormalForm.Laws

------------------------------------------------------------------------
-- Booleans and integers

not-true : (b : Bool) → not b ≡ True → b ≡ False
not-true False _ = refl

true≢false : {A : Set} → True ≡ False → A
true≢false ()

negate-nonzero : (i : Integer) → (i == 0) ≡ False → (negate i == 0) ≡ False
negate-nonzero (pos zero)    ()
negate-nonzero (pos (suc _)) _ = refl
negate-nonzero (negsuc _)    _ = refl

mul-nonzero : (i n : Integer) → (i == 0) ≡ False → (n == 0) ≡ False → (i * n == 0) ≡ False
mul-nonzero (pos zero)    _             () _
mul-nonzero (pos (suc _)) (pos zero)    _ ()
mul-nonzero (negsuc _)    (pos zero)    _ ()
mul-nonzero (pos (suc _)) (pos (suc _)) _ _ = refl
mul-nonzero (pos (suc _)) (negsuc _)    _ _ = refl
mul-nonzero (negsuc _)    (pos (suc _)) _ _ = refl
mul-nonzero (negsuc _)    (negsuc _)    _ _ = refl

-- x + negate y ≡ 0 means x ≡ y
sub-zero : (x y : Integer) → x + negate y ≡ 0 → x ≡ y
sub-zero x y h =
  trans (sym (addInteger-idʳ x))
    (trans (cong (x +_) (sym (negate-invˡ y)))
      (trans (sym (addInteger-assoc x (negate y) y))
        (trans (cong (_+ y) h) (addInteger-idˡ y))))

module _ {k : Set} ⦃ iOrd : Ord k ⦄ ⦃ iLaw : IsLawfulOrd k ⦄ where

  ----------------------------------------------------------------------
  -- The strict order on atoms

  cmp-lt : (a b : k) → compare a b ≡ LT → (a < b) ≡ True
  cmp-lt a b eq = trans (compareLt a b) (cong (_== LT) eq)

  cmp-gt : (a b : k) → compare a b ≡ GT → (b < a) ≡ True
  cmp-gt a b eq = trans (lt2gt b a) (trans (compareGt a b) (cong (_== GT) eq))

  cmp-eq : (a b : k) → compare a b ≡ EQ → a ≡ b
  cmp-eq a b eq = equality a b (trans (compareEq a b) (cong (_== EQ) eq))

  lt-neq : (x y : k) → (x < y) ≡ True → (x == y) ≡ False
  lt-neq x y p =
    not-true (x == y) (&&-leftTrue' (x < y) (x <= y) (x /= y) (lt2LteNeq x y) p)

  lt-trans : (x y z : k) → (x < y) ≡ True → (y < z) ≡ True → (x < z) ≡ True
  lt-trans x y z p q with x == z in e
  ... | False =
    trans (lt2LteNeq x z)
      (&&-semantics (x <= z) (x /= z)
        (transitivity x y z (&&-semantics (x <= y) (y <= z) (lt2lte x y p) (lt2lte y z q)))
        (cong not e))
  ... | True with refl ← equality x z e =
    true≢false (trans (sym (antisymmetry x y
                         (&&-semantics (x <= y) (y <= x) (lt2lte x y p) (lt2lte y x q))))
                  (lt-neq x y p))

  ----------------------------------------------------------------------
  -- The invariant

  -- Every atom of the unit is strictly above a.
  Below : k → NormUnit k → Set
  Below a [] = ⊤
  Below a ((b , _) ∷ u) = ((a < b) ≡ True) × Below a u

  -- Strictly sorted by atom, with no zero exponents.
  Normal : NormUnit k → Set
  Normal [] = ⊤
  Normal ((a , i) ∷ u) = ((i == 0) ≡ False) × (Below a u × Normal u)

  below-weaken : (a b : k) (u : NormUnit k) → (a < b) ≡ True → Below b u → Below a u
  below-weaken a b [] p _ = tt
  below-weaken a b ((c , _) ∷ u) p (q , r) = lt-trans a b c p q , below-weaken a b u p r

  -- An atom below a unit has exponent zero in it.
  below-expo : (a : k) (u : NormUnit k) → Below a u → expo a u ≡ 0
  below-expo a [] _ = refl
  below-expo a ((b , i) ∷ u) (p , r) =
    trans (cong (λ z → (if z then i else 0) + expo a u) (lt-neq a b p))
      (trans (addInteger-idˡ (expo a u)) (below-expo a u r))

  ----------------------------------------------------------------------
  -- The operations preserve the invariant

  below-cons : (c a : k) (i : Integer) (u : NormUnit k)
    → (c < a) ≡ True → Below c u → Below c (cons a i u)
  below-cons c a i u p r with i == 0
  ... | True  = r
  ... | False = p , r

  below-mul : (c : k) (u v : NormUnit k) → Below c u → Below c v → Below c (u *: v)
  below-merge : (c : k) (x : k × Integer) (xs v : NormUnit k)
    → Below c (x ∷ xs) → Below c v → Below c (merge x xs v)

  below-mul c [] v _ s = s
  below-mul c (x ∷ xs) v r s = below-merge c x xs v r s

  below-merge c x xs [] r _ = r
  below-merge c (a , i) xs ((b , j) ∷ ys) (p , r) (q , s) with compare a b in eq
  ... | LT = p , below-mul c xs ((b , j) ∷ ys) r (q , s)
  ... | EQ = below-cons c a (i + j) (xs *: ys) p (below-mul c xs ys r s)
  ... | GT = q , below-merge c (a , i) xs ys (p , r) s

  normal-cons : (a : k) (i : Integer) (u : NormUnit k)
    → Below a u → Normal u → Normal (cons a i u)
  normal-cons a i u r n with i == 0 in eq
  ... | True  = n
  ... | False = eq , (r , n)

  normal-mul : (u v : NormUnit k) → Normal u → Normal v → Normal (u *: v)
  normal-merge : (x : k × Integer) (xs v : NormUnit k)
    → Normal (x ∷ xs) → Normal v → Normal (merge x xs v)

  normal-mul [] v _ nv = nv
  normal-mul (x ∷ xs) v nu nv = normal-merge x xs v nu nv

  normal-merge x xs [] nu _ = nu
  normal-merge (a , i) xs ((b , j) ∷ ys) (zi , (ra , nxs)) (zj , (rb , nys))
    with compare a b in eq
  ... | LT =
    zi , ( below-mul a xs ((b , j) ∷ ys) ra
             (cmp-lt a b eq , below-weaken a b ys (cmp-lt a b eq) rb)
         , normal-mul xs ((b , j) ∷ ys) nxs (zj , (rb , nys)) )
  ... | GT =
    zj , ( below-merge b (a , i) xs ys
             (cmp-gt a b eq , below-weaken b a xs (cmp-gt a b eq) ra) rb
         , normal-merge (a , i) xs ys (zi , (ra , nxs)) nys )
  ... | EQ with refl ← cmp-eq a b eq =
    normal-cons a (i + j) (xs *: ys) (below-mul a xs ys ra rb) (normal-mul xs ys nxs nys)

  below-invert : (c : k) (u : NormUnit k) → Below c u → Below c (invert u)
  below-invert c [] _ = tt
  below-invert c ((a , i) ∷ u) (p , r) = p , below-invert c u r

  normal-invert : (u : NormUnit k) → Normal u → Normal (invert u)
  normal-invert [] _ = tt
  normal-invert ((a , i) ∷ u) (z , (r , n)) =
    negate-nonzero i z , (below-invert a u r , normal-invert u n)

  normal-div : (u v : NormUnit k) → Normal u → Normal v → Normal (u /: v)
  normal-div u v nu nv = normal-mul u (invert v) nu (normal-invert v nv)

  below-scale : (c : k) (m : Integer) (u : NormUnit k) → Below c u → Below c (scale m u)
  below-scale c m [] _ = tt
  below-scale c m ((a , i) ∷ u) (p , r) = p , below-scale c m u r

  normal-scale : (m : Integer) (u : NormUnit k)
    → (m == 0) ≡ False → Normal u → Normal (scale m u)
  normal-scale m [] _ _ = tt
  normal-scale m ((a , i) ∷ u) zm (z , (r , n)) =
    mul-nonzero i m z zm , (below-scale a m u r , normal-scale m u zm n)

  normal-pow : (u : NormUnit k) (m : Integer) → Normal u → Normal (u ^: m)
  normal-pow u m n with m == 0 in eq
  ... | True  = tt
  ... | False = normal-scale m u eq n

  ----------------------------------------------------------------------
  -- isOne is a complete test on normal forms

  isOne-sound : (u : NormUnit k) → isOne u ≡ True → (c : k) → expo c u ≡ 0
  isOne-sound [] _ c = refl

  isOne-complete : (u : NormUnit k) → Normal u → ((c : k) → expo c u ≡ 0) → isOne u ≡ True
  isOne-complete [] _ _ = refl
  isOne-complete ((a , i) ∷ u) (z , (r , _)) h =
    true≢false (trans (sym (equality' i 0 i≡0)) z)
    where
      i≡0 : i ≡ 0
      i≡0 =
        trans (sym (addInteger-idʳ i))
          (trans (cong (i +_) (sym (below-expo a u r)))
            (trans (cong (λ b → (if b then i else 0) + expo a u) (sym (eqReflexivity a)))
              (h a)))

  -- The check the unifier makes, isOne (u /: v), holds exactly when u and v
  -- give every atom the same exponent.
  same-sound : (u v : NormUnit k) → isOne (u /: v) ≡ True
    → (c : k) → expo c u ≡ expo c v
  same-sound u v h c =
    sub-zero (expo c u) (expo c v)
      (trans (sym (expo-div c u v)) (isOne-sound (u /: v) h c))

  same-complete : (u v : NormUnit k) → Normal u → Normal v
    → ((c : k) → expo c u ≡ expo c v) → isOne (u /: v) ≡ True
  same-complete u v nu nv h =
    isOne-complete (u /: v) (normal-div u v nu nv)
      (λ c → trans (expo-div c u v)
               (trans (cong (_+ negate (expo c v)) (h c)) (n-n≡0-Integer (expo c v))))
