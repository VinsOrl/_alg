# Week 13 — Lambda Calculus in Lean: Terms as Data, Proofs About Reduction

This week I rebuilt the untyped lambda calculus inside Lean 4 and proved things about it. The reference project ([ccc115a/alg week14-lean](https://github.com/ccc115a/alg/tree/main/_more/homework/week14-lean)) writes λ-terms directly as Lean `fun`s and lets Lean do the β-reduction. That is a neat trick, but it has a limit, and the reference README points it out itself: Lean is *typed*, so `x x` doesn't typecheck and Ω = (λx. x x)(λx. x x) can't be written.

So I went the other way. Here a λ-term is **data** (a Lean `inductive`), β-reduction is a **relation** I define, and the theorems are about that relation. Now Ω is just a value, and I can prove it never reaches a normal form.

What's in this folder:

- `LambdaLean/Syntax.lean`: de Bruijn terms (`var`/`lam`/`app`), renaming, substitution, shift, and the substitution lemmas
- `LambdaLean/Reduction.lean`: one β-step `⟶`, many steps `⇝*`, a normalizer that is proved sound, I/K/S examples, and Ω
- `LambdaLean/Church.lean`: Church numerals, succ/add/mul, true/false/if, isZero, all proved by computation
- `LambdaLean/Theorems.lean`: closedness is preserved, parallel reduction has the diamond property, and Church–Rosser holds
- `LambdaLean.lean`: imports the four files so `lake build` checks all of them
- `lakefile.toml`, `lean-toolchain` (pinned to `v4.36.0`), `lake-manifest.json`: the Lake project, with **no dependencies** (no Mathlib, no minilib)

```bash
lake build
```

53 theorems compile, with no `sorry`.

## AI usage

This week was done with AI assistance (Claude Code). The section [How I used AI](#how-i-used-ai) below says what I asked for, what went right, and what the compiler caught. Every output and `#print axioms` line in this README was copied from real Lean output.

---

## Overview: why de Bruijn indices

A λ-term has three shapes: a variable, an abstraction `λx. t`, and an application `t u`. The annoying part is names. `λx.x` and `λy.y` are "the same" term, and substitution must rename bound variables to avoid capture.

**de Bruijn indices** get rid of names. A variable is a number that says how many `λ`s up its binder is:

| Named | de Bruijn | In Lean |
|---|---|---|
| `λx. x` (I) | `λ.0` | `lam (var 0)` |
| `λx.λy. x` (K) | `λ.λ.1` | `lam (lam (var 1))` |
| `λx. x x` (ω) | `λ.(0 0)` | `lam (app (var 0) (var 0))` |

Now α-equivalent terms are *literally equal*, and Lean can even decide equality (`deriving DecidableEq`).

The price is index arithmetic. Under a binder every free variable is one higher, so substitution has to **shift**. I made this manageable by using *parallel* substitution: `subst σ t` replaces every free `var n` with `σ n` at once. Then

- `shift t = rename Nat.succ t`, which moves everything up by one
- β-substitution `t[s] = subst (cons s var) t`, which puts `s` for `0` and lowers the rest

Everything about substitution then follows from four lemmas: rename∘rename, subst∘rename, rename∘subst, and subst∘subst. Each one is a single induction where the `lam` case boils down to `funext n; cases n`.

---

## What I proved, file by file

### 1. Syntax

```lean
inductive Term where
  | var : Nat → Term
  | lam : Term → Term
  | app : Term → Term → Term
```

The two lemmas everything else uses:

```lean
theorem rename_inst : rename ρ (inst t s) = inst (rename (upr ρ) t) (rename ρ s)
theorem subst_inst  : subst σ (inst t s)  = inst (subst (up σ) t) (subst σ s)
```

They say "substituting after a β-step = β-step after substituting". The diamond proof's hardest case is exactly this.

### 2. Reduction

`Step` is one β-step anywhere, including under a `λ`. `Steps` (`⇝*`) is "zero or more steps":

```lean
inductive Steps : Term → Term → Prop
  | refl : Steps t t
  | head : Step t u → Steps u v → Steps t v
```

**Proof by computation.** I wrote `step?`, a normal-order evaluator (always reduce the leftmost-outermost redex), and `normN n t`, which runs it up to `n` times. Then I proved that it never lies:

```lean
theorem normN_sound (n : Nat) (t : Term) : t ⇝* normN n t
```

After that, any concrete reduction is one line. `decide` runs the normalizer inside Lean's kernel, and the soundness theorem turns the result into a real `⇝*` proof:

```lean
theorem SKK_red : app (app S K) K ⇝* I := steps_of_normN 10 (by decide)
```

The general facts are proved by hand, for *every* term `a`, not just examples:

- `I_red : app I a ⇝* a`
- `K_red : app (app K a) b ⇝* a`. This needs the lemma `inst (shift a) b = a`: shifting `a` and then substituting into the new hole gives `a` back.

**Ω doesn't normalize.** I didn't stop at "the evaluator ran out of fuel", because that proves nothing. The proof:

1. `ω` is normal: a variable can't step, so `var 0 (var 0)` can't either.
2. `Ω_step`: the only step from Ω is β, which gives Ω back.
3. `Ω_steps`: so everything Ω reaches is Ω.
4. `Ω_no_normal_form : ¬ ∃ u, Ω ⇝* u ∧ Normal u`, because Ω itself steps.

Build output:

```
info: LambdaLean/Reduction.lean:168:0: "S K K normalizes to λ.0"
info: LambdaLean/Reduction.lean:169:0: "Ω after 5 steps is still (λ.(0 0) λ.(0 0))"
```

### 3. Church numerals

`church n = λf.λx. fⁿ x`, plus `succ`, `add = λm n f x. m f (n f x)`, `mul = λm n f. m (n f)`, `tru`, `fls`, `churchIf`, and `isZero`. Proved by computation:

| Theorem | Statement |
|---|---|
| `succ_2` | `succ 2 ⇝* 3` |
| `add_2_3` | `add 2 3 ⇝* 5` |
| `mul_2_3` | `mul 2 3 ⇝* 6` |
| `mul_3_add_1_2` | `mul 3 (add 1 2) ⇝* 9` |
| `ite_true` / `ite_false` | `if true 1 2 ⇝* 1`, `if false 1 2 ⇝* 2` |
| `isZero_0` / `isZero_2` | `isZero 0 ⇝* true`, `isZero 2 ⇝* false` |

`toNat?` reads a numeral back as a number for the demos:

```
info: LambdaLean/Church.lean:64:0: some 5
info: LambdaLean/Church.lean:65:0: some 12
info: LambdaLean/Church.lean:66:0: "add 2 3 = λ.λ.(1 (1 (1 (1 (1 0)))))"
```

### 4. Theorems

**Closed stays closed.** `WS k t` means "every free variable of `t` is below `k`", and `Closed t = WS 0 t`.

```lean
theorem step_ws  : t ⟶ u → WS n t → WS n u
theorem steps_closed : t ⇝* u → Closed t → Closed u
```

The key is `ws_subst`: if `t` lives in scope `n` and each `σ i` lives in scope `m`, then `subst σ t` lives in scope `m`. `omega` does all the index arithmetic.

**Reflexive and transitive.** `steps_refl` and `steps_trans`. Transitivity is a one-line induction on the first path.

**Diamond property for parallel reduction.** `Par` reduces any set of redexes at once. The proof uses Takahashi's trick: define the *complete development* `cd t`, which contracts every redex that is visible in `t`. The key lemma is

```lean
theorem par_cd : Par t u → Par u (cd t)
```

"Whatever you did in one parallel step, `cd t` is still reachable." The diamond then needs no case analysis at all:

```lean
theorem par_diamond (pu : Par t u) (pv : Par t v) : ∃ w, Par u w ∧ Par v w :=
  ⟨cd t, par_cd pu, par_cd pv⟩
```

**Church–Rosser (the stretch goal).** Since `⟶ ⊆ Par ⊆ ⇝*`, the diamond lifts to `⇝*` through a "strip lemma":

```lean
theorem church_rosser : t ⇝* u → t ⇝* v → ∃ w, u ⇝* w ∧ v ⇝* w
theorem normal_form_unique : t ⇝* u → t ⇝* v → Normal u → Normal v → u = v
```

So a term has at most one normal form. That's why "`add 2 3` normalizes to 5" is a meaningful statement.

### Which axioms?

As in week12, I asked Lean, using a scratch file that imports the project:

```
'Lambda.church_rosser' depends on axioms: [propext, Quot.sound]
'Lambda.par_diamond' depends on axioms: [propext, Quot.sound]
'Lambda.steps_closed' depends on axioms: [propext, Quot.sound]
'Lambda.Ω_no_normal_form' does not depend on any axioms
'Lambda.add_2_3' depends on axioms: [propext]
'Lambda.mul_3_add_1_2' depends on axioms: [propext]
'Lambda.normal_form_unique' depends on axioms: [propext, Quot.sound]
'Lambda.K_red' depends on axioms: [propext, Quot.sound]
```

`propext` comes from `simp`, and `Quot.sound` comes from `funext`, which I use to compare substitutions. Neither is `Classical.choice`, so everything here is constructive. There's no `sorryAx`, and no `Lean.ofReduceBool` either, because I never used `native_decide`.

---

## What is *not* proven

- **Church facts are for concrete numbers only.** I proved `add 2 3 ⇝* 5`, but not `∀ m n, add (church m) (church n) ⇝* church (m+n)`. That would need an induction over `iterate`.
- **The normalizer is sound but not complete.** If `normN` says `u`, then `t ⇝* u`. I did *not* prove that normal order always finds a normal form when one exists (the standardization theorem), or that `step? t = none ↔ Normal t`.
- **No η-reduction, no types.** It's only β, and only the untyped calculus.

## How I used AI

I did this week with Claude Code, in one prompt that listed the steps: read the reference, write a spec, build the four files, write docs, run a code review and a security audit, and report. The agent read the reference repo, wrote `SPEC.md`, and asked an "advisor" model to check the plan before each step.

**What it got right**

- It chose parallel substitution (rename/subst) instead of the textbook "shift by d above cutoff c". That's what kept the diamond proof short: every substitution fact is one of four composition lemmas.
- It made Church proofs go through a *proved-sound* normalizer plus `decide`, instead of `native_decide` (which would add an axiom) or hand-written step chains.
- All of `Theorems.lean` (diamond and Church–Rosser) compiled on the first try.

**What the compiler caught**

- `Syntax.lean`: a `; rfl` after a `simp only` that had already closed the goal, giving `error: No goals to be solved`.
- `Reduction.lean`, `step?_sound`: the agent handled `app (var n) s` and `app (app ..) s` with one wildcard case. But `simp` simplified `step? (var n)` to `none` first, so the shapes differed (`Tactic 'split' failed`). The fix was to split them into two cases.
- `Ω_steps`: the first version used `generalize ... at h` and the induction hypothesis came out in the wrong direction (`Type mismatch ... v✝ = u✝`). Stating the lemma as `t ⇝* u → t = Ω → u = Ω` fixed it.

**What the compiler can't catch**

An advisor check before the code review found that I'd named the Church if-then-else `ite`, which shadows Lean's own `ite` (the thing `if … then … else` turns into) inside `namespace Lambda`. It compiled fine, but it was a trap for later code, so I renamed it to `churchIf`.

---

## Takeaways

- Deep embedding (terms as data) vs. shallow embedding (terms as Lean `fun`s): the shallow one is free but can't express Ω. The deep one costs index lemmas but lets you prove things *about* reduction.
- de Bruijn + parallel substitution = four composition lemmas, and then everything else is routine.
- "Proof by computation" is only a proof if the evaluator is proved sound. `normN_sound` is the bridge.
- The diamond property holds for *parallel* reduction, not single-step β. Takahashi's `cd` makes it a two-line corollary.

## Check myself

1. **Why can't the reference project write Ω, and why can I?**
   It uses Lean `fun`s, which are typed, so `x x` needs `x : A` and `x : A → B` at once. Here a term is just a tree of `var`/`lam`/`app`, and no typing is involved.
2. **Why does `K_red` need `inst_shift`?**
   `K a` steps to `λ. shift a`, because `a` moved under a binder. Applying that to `b` substitutes `b` for the new `var 0`, which doesn't occur in `shift a`. So the result is `a` again.
3. **Why prove the diamond for `Par` and not for `⟶`?**
   For `⟶` it's false. `(λx. x x)((λy.y) z)` can step two ways, and joining them may need *two* steps on one side. `Par` can do many redexes in one step, so it closes the square in one step.
4. **Is `normN 1000 Ω = Ω` a proof that Ω doesn't normalize?**
   No. It only shows 1000 steps weren't enough. `Ω_no_normal_form` proves that *no* number of steps reaches a normal form.

---

## Running it

```bash
lake build
```

There are no dependencies, so this only needs Lean 4.36.0 (elan fetches it from `lean-toolchain`). It builds the four files (12 jobs) and prints the `#eval` demos shown above as `info:` lines. To see axioms, create a scratch file containing `import LambdaLean` and `#print axioms Lambda.church_rosser`, then run `lake env lean <file>` on it.
