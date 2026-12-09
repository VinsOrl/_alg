import LambdaLean.Reduction

/-!
# Church encodings, proved by computation

Every proof here has the same shape. `normN` runs the normalizer, and `decide`
checks in the kernel that the result is the expected term. Then
`steps_of_normN` turns that into a real `⇝*` proof. Only the kernel is trusted.
-/

namespace Lambda
open Term

/-- `f (f (... (f x)))` with `n` copies of `f = var 1` and `x = var 0`. -/
def iterate : Nat → Term
  | 0 => var 0
  | n + 1 => app (var 1) (iterate n)

/-- Church numeral `n = λf.λx. fⁿ x`. -/
def church (n : Nat) : Term := lam (lam (iterate n))

/-- Read a numeral back, if the term is one. -/
def toNat? : Term → Option Nat
  | lam (lam body) => go body
  | _ => none
where
  go : Term → Option Nat
    | var 0 => some 0
    | app (var 1) t => (go t).map (· + 1)
    | _ => none

/-- succ = λn.λf.λx. f (n f x) -/
def succ : Term := lam (lam (lam (app (var 1) (app (app (var 2) (var 1)) (var 0)))))
/-- add = λm.λn.λf.λx. m f (n f x) -/
def add : Term :=
  lam (lam (lam (lam (app (app (var 3) (var 1)) (app (app (var 2) (var 1)) (var 0))))))
/-- mul = λm.λn.λf. m (n f) -/
def mul : Term := lam (lam (lam (app (var 2) (app (var 1) (var 0)))))

/-- true = λt.λf. t -/
def tru : Term := lam (lam (var 1))
/-- false = λt.λf. f -/
def fls : Term := lam (lam (var 0))
/-- churchIf = λb.λx.λy. b x y -/
def churchIf : Term := lam (lam (lam (app (app (var 2) (var 1)) (var 0))))
/-- isZero = λn. n (λ_. false) true -/
def isZero : Term := lam (app (app (var 0) (lam fls)) tru)

theorem succ_2 : app succ (church 2) ⇝* church 3 := steps_of_normN 20 (by decide)
theorem add_2_3 : app (app add (church 2)) (church 3) ⇝* church 5 :=
  steps_of_normN 50 (by decide)
theorem mul_2_3 : app (app mul (church 2)) (church 3) ⇝* church 6 :=
  steps_of_normN 50 (by decide)
theorem mul_3_add_1_2 :
    app (app mul (church 3)) (app (app add (church 1)) (church 2)) ⇝* church 9 :=
  steps_of_normN 100 (by decide)
theorem ite_true : app (app (app churchIf tru) (church 1)) (church 2) ⇝* church 1 :=
  steps_of_normN 20 (by decide)
theorem ite_false : app (app (app churchIf fls) (church 1)) (church 2) ⇝* church 2 :=
  steps_of_normN 20 (by decide)
theorem isZero_0 : app isZero (church 0) ⇝* tru := steps_of_normN 20 (by decide)
theorem isZero_2 : app isZero (church 2) ⇝* fls := steps_of_normN 20 (by decide)

#eval toNat? (normN 100 (app (app add (church 2)) (church 3)))   -- some 5
#eval toNat? (normN 100 (app (app mul (church 3)) (church 4)))   -- some 12
#eval s!"add 2 3 = {normN 100 (app (app add (church 2)) (church 3))}"

end Lambda
