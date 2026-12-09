/-!
# Syntax: untyped λ-terms with de Bruijn indices

`var n` points at the binder `n` levels up, so `λx.λy.x` is `lam (lam (var 1))`.
No names means no α-renaming: equal terms are literally equal.

Substitution is *parallel*: `subst σ t` replaces every free `var n` by `σ n`.
Renaming `rename ρ` is the special case where variables go to variables.
-/

namespace Lambda

inductive Term where
  | var : Nat → Term
  | lam : Term → Term
  | app : Term → Term → Term
  deriving Repr, DecidableEq

open Term

/-- Print terms as `λ.(1 0)`, so `#eval` output is readable. -/
def Term.pretty : Term → String
  | var n => toString n
  | lam t => "λ." ++ t.pretty
  | app t u => "(" ++ t.pretty ++ " " ++ u.pretty ++ ")"

instance : ToString Term := ⟨Term.pretty⟩

/-- Lift a renaming under one binder: `0` stays bound, the rest move up. -/
def upr (ρ : Nat → Nat) : Nat → Nat
  | 0 => 0
  | n + 1 => ρ n + 1

def rename (ρ : Nat → Nat) : Term → Term
  | var n => var (ρ n)
  | lam t => lam (rename (upr ρ) t)
  | app t u => app (rename ρ t) (rename ρ u)

/-- Shift every free variable up by one (needed when going under a binder). -/
def shift (t : Term) : Term := rename Nat.succ t

/-- Lift a substitution under one binder. -/
def up (σ : Nat → Term) : Nat → Term
  | 0 => var 0
  | n + 1 => shift (σ n)

def subst (σ : Nat → Term) : Term → Term
  | var n => σ n
  | lam t => lam (subst (up σ) t)
  | app t u => app (subst σ t) (subst σ u)

/-- `cons s σ` sends `0 ↦ s` and `n+1 ↦ σ n`. -/
def cons (s : Term) (σ : Nat → Term) : Nat → Term
  | 0 => s
  | n + 1 => σ n

/-- β-substitution `t[s]`: put `s` for `var 0` and lower the other free variables. -/
def inst (t s : Term) : Term := subst (cons s var) t

/-! ## The four composition lemmas (each is one induction) -/

theorem rename_rename (ρ ρ' : Nat → Nat) (t : Term) :
    rename ρ (rename ρ' t) = rename (fun n => ρ (ρ' n)) t := by
  induction t generalizing ρ ρ' with
  | var n => rfl
  | lam t ih =>
    have : (fun n => upr ρ (upr ρ' n)) = upr (fun n => ρ (ρ' n)) := by
      funext n; cases n <;> rfl
    simp only [rename, ih, this]
  | app t u iht ihu => simp only [rename, iht, ihu]

theorem subst_rename (σ : Nat → Term) (ρ : Nat → Nat) (t : Term) :
    subst σ (rename ρ t) = subst (fun n => σ (ρ n)) t := by
  induction t generalizing σ ρ with
  | var n => rfl
  | lam t ih =>
    have : (fun n => up σ (upr ρ n)) = up (fun n => σ (ρ n)) := by
      funext n; cases n <;> rfl
    simp only [rename, subst, ih, this]
  | app t u iht ihu => simp only [rename, subst, iht, ihu]

theorem rename_subst (ρ : Nat → Nat) (σ : Nat → Term) (t : Term) :
    rename ρ (subst σ t) = subst (fun n => rename ρ (σ n)) t := by
  induction t generalizing ρ σ with
  | var n => rfl
  | lam t ih =>
    have : (fun n => rename (upr ρ) (up σ n)) = up (fun n => rename ρ (σ n)) := by
      funext n; cases n with
      | zero => rfl
      | succ n => simp only [up, shift, rename_rename]; rfl
    simp only [rename, subst, ih, this]
  | app t u iht ihu => simp only [rename, subst, iht, ihu]

theorem subst_subst (σ τ : Nat → Term) (t : Term) :
    subst σ (subst τ t) = subst (fun n => subst σ (τ n)) t := by
  induction t generalizing σ τ with
  | var n => rfl
  | lam t ih =>
    have : (fun n => subst (up σ) (up τ n)) = up (fun n => subst σ (τ n)) := by
      funext n; cases n with
      | zero => rfl
      | succ n => simp only [up, shift, subst_rename, rename_subst]
    simp only [subst, ih, this]
  | app t u iht ihu => simp only [subst, iht, ihu]

theorem subst_var (t : Term) : subst var t = t := by
  induction t with
  | var n => rfl
  | lam t ih =>
    have : up var = var := by funext n; cases n <;> rfl
    simp only [subst, this, ih]
  | app t u iht ihu => simp only [subst, iht, ihu]

/-! ## β-substitution commutes with renaming and substitution -/

theorem inst_shift (t s : Term) : inst (shift t) s = t := by
  simp only [inst, shift, subst_rename]
  exact subst_var t

theorem rename_inst (ρ : Nat → Nat) (t s : Term) :
    rename ρ (inst t s) = inst (rename (upr ρ) t) (rename ρ s) := by
  simp only [inst, rename_subst, subst_rename]
  congr 1; funext n; cases n <;> rfl

theorem subst_inst (σ : Nat → Term) (t s : Term) :
    subst σ (inst t s) = inst (subst (up σ) t) (subst σ s) := by
  simp only [inst, subst_subst]
  congr 1; funext n; cases n with
  | zero => rfl
  | succ n => simp only [up, shift, subst_rename]; exact (subst_var _).symm

end Lambda
