import LambdaLean.Reduction

/-!
# Theorems

1. A β-step keeps a term well-scoped, so closed terms stay closed.
2. `⇝*` is reflexive and transitive (`Steps.refl`, `Steps.trans`; restated below).
3. Parallel reduction has the diamond property (Takahashi's complete development).
4. Church–Rosser: `⇝*` is confluent.
-/

namespace Lambda
open Term

/-! ## 1. Well-scopedness -/

/-- `WS k t`: every free variable of `t` is `< k`. `Closed t` is `WS 0 t`. -/
def WS (k : Nat) : Term → Prop
  | var i => i < k
  | lam t => WS (k + 1) t
  | app t u => WS k t ∧ WS k u

def Closed (t : Term) : Prop := WS 0 t

theorem ws_rename {n m : Nat} {ρ : Nat → Nat} {t : Term}
    (h : WS n t) (hρ : ∀ i, i < n → ρ i < m) : WS m (rename ρ t) := by
  induction t generalizing n m ρ with
  | var i => exact hρ i h
  | lam t ih =>
    refine ih (n := n + 1) h fun i hi => ?_
    cases i with
    | zero => simp [upr]
    | succ i => simp only [upr]; have := hρ i (by omega); omega
  | app t u iht ihu => exact ⟨iht h.1 hρ, ihu h.2 hρ⟩

theorem ws_subst {n m : Nat} {σ : Nat → Term} {t : Term}
    (h : WS n t) (hσ : ∀ i, i < n → WS m (σ i)) : WS m (subst σ t) := by
  induction t generalizing n m σ with
  | var i => exact hσ i h
  | lam t ih =>
    refine ih (n := n + 1) h fun i hi => ?_
    cases i with
    | zero => show 0 < m + 1; omega
    | succ i => exact ws_rename (hσ i (by omega)) fun j hj => by simp; omega
  | app t u iht ihu => exact ⟨iht h.1 hσ, ihu h.2 hσ⟩

theorem ws_inst {n : Nat} {t s : Term} (ht : WS (n + 1) t) (hs : WS n s) :
    WS n (inst t s) :=
  ws_subst ht fun i hi => by
    cases i with
    | zero => exact hs
    | succ i => show i < n; omega

/-- A β-step never creates free variables. -/
theorem step_ws {n : Nat} {t u : Term} (s : t ⟶ u) (h : WS n t) : WS n u := by
  induction s generalizing n with
  | beta => exact ws_inst h.1 h.2
  | appL _ ih => exact ⟨ih h.1, h.2⟩
  | appR _ ih => exact ⟨h.1, ih h.2⟩
  | lam _ ih => exact ih h

theorem steps_ws {n : Nat} {t u : Term} (s : t ⇝* u) (h : WS n t) : WS n u := by
  induction s with
  | refl => exact h
  | head s _ ih => exact ih (step_ws s h)

theorem step_closed {t u : Term} (s : t ⟶ u) (h : Closed t) : Closed u := step_ws s h
theorem steps_closed {t u : Term} (s : t ⇝* u) (h : Closed t) : Closed u := steps_ws s h

/-! ## 2. Reflexive and transitive -/

theorem steps_refl (t : Term) : t ⇝* t := Steps.refl
theorem steps_trans {t u v : Term} : t ⇝* u → u ⇝* v → t ⇝* v := Steps.trans

/-! ## 3. Parallel reduction and the diamond property -/

/-- Reduce any set of visible redexes at once. -/
inductive Par : Term → Term → Prop
  | var (n) : Par (var n) (var n)
  | lam {t t'} : Par t t' → Par (lam t) (lam t')
  | app {t t' u u'} : Par t t' → Par u u' → Par (app t u) (app t' u')
  | beta {t t' u u'} : Par t t' → Par u u' → Par (app (lam t) u) (inst t' u')

theorem par_refl (t : Term) : Par t t := by
  induction t with
  | var n => exact Par.var n
  | lam _ ih => exact Par.lam ih
  | app _ _ ih₁ ih₂ => exact Par.app ih₁ ih₂

theorem step_par {t u : Term} (s : t ⟶ u) : Par t u := by
  induction s with
  | beta => exact Par.beta (par_refl _) (par_refl _)
  | appL _ ih => exact Par.app ih (par_refl _)
  | appR _ ih => exact Par.app (par_refl _) ih
  | lam _ ih => exact Par.lam ih

theorem par_steps {t u : Term} (p : Par t u) : t ⇝* u := by
  induction p with
  | var => exact Steps.refl
  | lam _ ih => exact Steps.lam ih
  | app _ _ ih₁ ih₂ => exact Steps.app ih₁ ih₂
  | beta _ _ ih₁ ih₂ => exact Steps.trans (Steps.app (Steps.lam ih₁) ih₂) (Steps.single Step.beta)

theorem par_rename {t t' : Term} (p : Par t t') (ρ : Nat → Nat) :
    Par (rename ρ t) (rename ρ t') := by
  induction p generalizing ρ with
  | var n => exact Par.var _
  | lam _ ih => exact Par.lam (ih _)
  | app _ _ ih₁ ih₂ => exact Par.app (ih₁ _) (ih₂ _)
  | beta _ _ ih₁ ih₂ => rw [rename_inst]; exact Par.beta (ih₁ _) (ih₂ _)

theorem par_subst {t t' : Term} {σ τ : Nat → Term} (p : Par t t')
    (hσ : ∀ n, Par (σ n) (τ n)) : Par (subst σ t) (subst τ t') := by
  have up_par : ∀ {σ τ : Nat → Term}, (∀ n, Par (σ n) (τ n)) → ∀ n, Par (up σ n) (up τ n) :=
    fun h n => by cases n with
      | zero => exact Par.var 0
      | succ n => exact par_rename (h n) _
  induction p generalizing σ τ with
  | var n => exact hσ n
  | lam _ ih => exact Par.lam (ih (up_par hσ))
  | app _ _ ih₁ ih₂ => exact Par.app (ih₁ hσ) (ih₂ hσ)
  | beta _ _ ih₁ ih₂ => rw [subst_inst]; exact Par.beta (ih₁ (up_par hσ)) (ih₂ hσ)

theorem par_inst {t t' s s' : Term} (pt : Par t t') (ps : Par s s') :
    Par (inst t s) (inst t' s') :=
  par_subst pt fun n => by cases n with
    | zero => exact ps
    | succ n => exact Par.var n

/-- Complete development: contract every redex visible in `t`, all at once. -/
def cd : Term → Term
  | var n => var n
  | lam t => lam (cd t)
  | app (lam t) u => inst (cd t) (cd u)
  | app t u => app (cd t) (cd u)

/-- Takahashi's lemma: anything one parallel step away from `t` can catch up to `cd t`. -/
theorem par_cd {t u : Term} (p : Par t u) : Par u (cd t) := by
  induction p with
  | var n => exact Par.var n
  | lam _ ih => exact Par.lam ih
  | @app t t' s s' pt _ ih₁ ih₂ =>
    cases t with
    | lam b =>
      cases pt with
      | lam pb =>
        cases ih₁ with
        | lam ih => exact Par.beta ih ih₂
    | var n => exact Par.app ih₁ ih₂
    | app _ _ => exact Par.app ih₁ ih₂
  | beta _ _ ih₁ ih₂ => exact par_inst ih₁ ih₂

theorem par_diamond {t u v : Term} (pu : Par t u) (pv : Par t v) :
    ∃ w, Par u w ∧ Par v w :=
  ⟨cd t, par_cd pu, par_cd pv⟩

/-! ## 4. Church–Rosser -/

theorem strip {t u v : Term} (p : Par t u) (s : t ⇝* v) : ∃ w, u ⇝* w ∧ Par v w := by
  induction s generalizing u with
  | refl => exact ⟨u, Steps.refl, p⟩
  | head s _ ih =>
    obtain ⟨w₁, pu, pt⟩ := par_diamond p (step_par s)
    obtain ⟨w, sw, pv⟩ := ih pt
    exact ⟨w, Steps.trans (par_steps pu) sw, pv⟩

theorem church_rosser {t u v : Term} (su : t ⇝* u) (sv : t ⇝* v) :
    ∃ w, u ⇝* w ∧ v ⇝* w := by
  induction su generalizing v with
  | refl => exact ⟨v, sv, Steps.refl⟩
  | head s _ ih =>
    obtain ⟨w₁, sw₁, pv⟩ := strip (step_par s) sv
    obtain ⟨w, su, sw⟩ := ih sw₁
    exact ⟨w, su, Steps.trans (par_steps pv) sw⟩

/-- A normal form is unique, if it exists. -/
theorem normal_form_unique {t u v : Term} (su : t ⇝* u) (sv : t ⇝* v)
    (nu : Normal u) (nv : Normal v) : u = v := by
  obtain ⟨w, uw, vw⟩ := church_rosser su sv
  have stays : ∀ {a b : Term}, a ⇝* b → Normal a → a = b := fun h na => by
    cases h with
    | refl => rfl
    | head s _ => exact absurd s (na _)
  rw [stays uw nu, stays vw nv]

end Lambda
