import LambdaLean.Syntax

/-!
# Reduction: β-steps, many steps, and a checked normalizer

`Step t u` is one β-step anywhere in `t`, including under a `lam` (full β).
`Steps` (`⇝*`) is zero or more steps.
`step?` is a normal-order evaluator, and `normN_sound` proves that its
answer really is reachable by `⇝*`. That lets `decide` prove reductions for us.
-/

namespace Lambda
open Term

inductive Step : Term → Term → Prop
  | beta {t s} : Step (app (lam t) s) (inst t s)
  | appL {t t' u} : Step t t' → Step (app t u) (app t' u)
  | appR {t u u'} : Step u u' → Step (app t u) (app t u')
  | lam {t t'} : Step t t' → Step (lam t) (lam t')

infix:50 " ⟶ " => Step

inductive Steps : Term → Term → Prop
  | refl {t} : Steps t t
  | head {t u v} : Step t u → Steps u v → Steps t v

infix:50 " ⇝* " => Steps

namespace Steps

theorem single {t u : Term} (h : t ⟶ u) : t ⇝* u := head h refl

theorem trans {t u v : Term} (h₁ : t ⇝* u) (h₂ : u ⇝* v) : t ⇝* v := by
  induction h₁ with
  | refl => exact h₂
  | head s _ ih => exact head s (ih h₂)

theorem lam {t t' : Term} (h : t ⇝* t') : Term.lam t ⇝* Term.lam t' := by
  induction h with
  | refl => exact refl
  | head s _ ih => exact head (Step.lam s) ih

theorem appL {t t' u : Term} (h : t ⇝* t') : app t u ⇝* app t' u := by
  induction h with
  | refl => exact refl
  | head s _ ih => exact head (Step.appL s) ih

theorem appR {t u u' : Term} (h : u ⇝* u') : app t u ⇝* app t u' := by
  induction h with
  | refl => exact refl
  | head s _ ih => exact head (Step.appR s) ih

theorem app {t t' u u' : Term} (h₁ : t ⇝* t') (h₂ : u ⇝* u') : app t u ⇝* app t' u' :=
  trans (appL h₁) (appR h₂)

end Steps

/-! ## A normal-order normalizer that is proved sound -/

/-- One leftmost-outermost step, or `none` if the term is normal. -/
def step? : Term → Option Term
  | var _ => none
  | lam t => match step? t with
    | some t' => some (lam t')
    | none => none
  | app (lam t) s => some (inst t s)
  | app t u => match step? t with
    | some t' => some (app t' u)
    | none => match step? u with
      | some u' => some (app t u')
      | none => none

theorem step?_sound {t u : Term} (h : step? t = some u) : t ⟶ u := by
  induction t generalizing u with
  | var n => simp [step?] at h
  | lam t ih =>
    simp only [step?] at h
    split at h
    · next t' e => cases h; exact Step.lam (ih e)
    · cases h
  | app t s iht ihs =>
    cases t with
    | lam b => simp only [step?] at h; cases h; exact Step.beta
    | var n =>
      simp only [step?] at h
      split at h
      · next u' e => cases h; exact Step.appR (ihs e)
      · cases h
    | app t₁ t₂ =>
      simp only [step?] at h
      split at h
      · next t' e => cases h; exact Step.appL (iht e)
      · split at h
        · next u' e => cases h; exact Step.appR (ihs e)
        · cases h

/-- Run `step?` at most `n` times. -/
def normN : Nat → Term → Term
  | 0, t => t
  | n + 1, t => match step? t with
    | some u => normN n u
    | none => t

theorem normN_sound (n : Nat) (t : Term) : t ⇝* normN n t := by
  induction n generalizing t with
  | zero => exact Steps.refl
  | succ n ih =>
    simp only [normN]
    split
    · next u e => exact Steps.head (step?_sound e) (ih u)
    · exact Steps.refl

/-- The workhorse for "proof by computation": `steps_of_normN 100 (by decide)`. -/
theorem steps_of_normN {t u : Term} (n : Nat) (h : normN n t = u) : t ⇝* u :=
  h ▸ normN_sound n t

/-! ## Worked examples: I, K, S -/

def I : Term := lam (var 0)
def K : Term := lam (lam (var 1))
def S : Term := lam (lam (lam (app (app (var 2) (var 0)) (app (var 1) (var 0)))))

/-- `I a ⇝* a` for every term `a`, open or closed. -/
theorem I_red (a : Term) : app I a ⇝* a := Steps.single Step.beta

/-- `K a b ⇝* a` for every `a` and `b`. -/
theorem K_red (a b : Term) : app (app K a) b ⇝* a := by
  have h : app (app K a) b ⟶ app (lam (shift a)) b := Step.appL Step.beta
  refine Steps.head h (Steps.head Step.beta ?_)
  rw [inst_shift]; exact Steps.refl

/-- `S K K` behaves like `I`; it even reduces to `I`. -/
theorem SKK_red : app (app S K) K ⇝* I := steps_of_normN 10 (by decide)

/-! ## Ω = (λx. x x)(λx. x x) has no normal form -/

def ω : Term := lam (app (var 0) (var 0))
def Ω : Term := app ω ω

def Normal (t : Term) : Prop := ∀ u, ¬ t ⟶ u

theorem var_normal (n : Nat) : Normal (var n) := fun _ h => nomatch h

theorem ω_normal : Normal ω := by
  intro u h
  cases h with
  | lam h => cases h with
    | appL h => exact var_normal _ _ h
    | appR h => exact var_normal _ _ h

/-- Ω can only step to itself. -/
theorem Ω_step {u : Term} (h : Ω ⟶ u) : u = Ω := by
  cases h with
  | beta => rfl
  | appL h => exact absurd h (ω_normal _)
  | appR h => exact absurd h (ω_normal _)

theorem Ω_steps {t u : Term} (h : t ⇝* u) (e : t = Ω) : u = Ω := by
  induction h with
  | refl => exact e
  | head s _ ih => subst e; exact ih (Ω_step s)

theorem Ω_no_normal_form : ¬ ∃ u, Ω ⇝* u ∧ Normal u := by
  intro ⟨u, h, hn⟩
  rw [Ω_steps h rfl] at hn
  exact hn Ω Step.beta

#eval s!"S K K normalizes to {normN 10 (app (app S K) K)}"
#eval s!"Ω after 5 steps is still {normN 5 Ω}"

end Lambda
