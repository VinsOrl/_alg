# Week 12 — Lean Proofs: Writing Math the Compiler Checks

This week I learned to write logic proofs in Lean 4 and have the compiler check them. The big idea that made it click for me: **a proof is a program**. If a proof is wrong, it fails to compile, the same way a function with the wrong return type does. Nobody has to trust me. `lake build` either passes or it doesn't.

The class material is [ccc-lean/lean-minilib](https://github.com/ccc-lean/lean-minilib), a tiny "small mathlib" (about 5,500 lines, no Mathlib, only Lean core). I followed the [Logic chapter of its book](https://ccc-lean.github.io/lean-minilib-books/book/html/Logic.html), which walks through `Minilib/Logic.lean` line by line.

Two extra references came later, both from the cccbook2026 site:

- [用 Lean 學數學](https://cccbook.github.io/cccbook2026/%E9%9B%BB%E8%85%A6/%E6%95%B8%E5%AD%B8/%E7%94%A8Lean%E5%AD%B8%E6%95%B8%E5%AD%B8/) ("Learn math with Lean"). Its chapter 2 (logic) covers the same ground as minilib, plus quantifiers. That's where my quantifier proofs and the [Mathlib-or-not test](#trying-the-cccbook-examples-without-mathlib) came from.
- [用 Lean 學 AI 數學證明](https://cccbook.github.io/cccbook2026/%E9%9B%BB%E8%85%A6/%E6%95%B8%E5%AD%B8/%E7%94%A8Lean%E5%AD%B8AI%E6%95%B8%E5%AD%B8%E8%AD%89%E6%98%8E/) ("Lean and AI math proofs"). The landing page is a table of contents for a book on the history of formal proof and AI provers (LCF, Coq, Mathlib, AlphaProof, LeanDojo, "vibe proving"). It has no code, but it gave me the bigger picture for the AI section.

What's in this folder:

- `Proofs/Implication.lean`: propositions and implication (5 proofs)
- `Proofs/AndOr.lean`: And, Or, Not, Iff (5 proofs)
- `Proofs/Classical.lean`: False, contradiction, classical logic (7 proofs)
- `Proofs/Quantifiers.lean`: ∀ and ∃ (7 proofs)
- `Proofs.lean`: imports the four files so `lake build` checks all of them
- `lakefile.toml`, `lean-toolchain`, `lake-manifest.json`: the Lake project, which pulls minilib from GitHub at a fixed commit

```bash
lake build
```

All 24 proofs compile with no `sorry`.

## AI usage

This week was done with AI assistance (Claude Code). The section [How I used AI](#how-i-used-ai) below says exactly what I asked for, what went right, and what the compiler caught. Every goal state and `#print axioms` result in these notes was copied from real Lean output, not written from memory.

---

## Overview: what Lean and minilib are

**Lean 4** is a programming language and a proof checker. You write a statement as a *type*, and a proof of it is a *value* of that type. If you can build the value, the statement is true. The kernel checks every step.

That's why proofs can be treated like programs. Here's the smallest example:

```lean
theorem imp_self' (p : Prop) : p → p := by
  intro hp
  exact hp
```

`p → p` reads "if p then p". As a program, it's a function that takes a proof of `p` and returns a proof of `p`, which is just the identity function. minilib even writes it that way: `theorem imp_refl (p : Prop) : p → p := id`.

**minilib** is a teaching library. Its big promise is "axiom transparency": the whole logic layer adds exactly one axiom, excluded middle (`em : p ∨ ¬ p`), and everything else is a theorem. CI fails if any theorem uses `sorry` or an extra axiom. That made it a good place to learn, because I could always ask Lean "which axioms did this proof use?" with `#print axioms`.

The one sentence from the Logic chapter that unlocked everything for me:

> In Lean, `¬` and `→` are both functions.

`¬ p` is literally defined as `p → False`. So "not p" means "give me a proof of p and I'll hand you a contradiction". Once I saw that, half the proofs became "write a function".

---

## Setup

### Installing Lean

The [install manual](https://lean-lang.org/install/manual/) says to pipe the elan installer into `sh`:

```bash
curl https://elan.lean-lang.org/elan-init.sh -sSf | sh
```

**Problem I hit:** the AI agent I was working with first tried to download the installer (from the raw GitHub URL, not `elan.lean-lang.org`) and run it in one single command. Its safety check blocked that. Fair enough, so I split it into separate steps: download first, look at what it fetches, then run it.

```bash
curl -sSfL https://raw.githubusercontent.com/leanprover/elan/master/elan-init.sh -o elan-init.sh
grep -n 'https://' elan-init.sh            # it only downloads from github.com/leanprover/elan/releases
sh elan-init.sh -y --default-toolchain none
```

`-y` skips the prompt (the manual says to choose `1`, the default, which is the same thing). `--default-toolchain none` means "don't install any Lean yet". Each project has a `lean-toolchain` file, and elan installs exactly that version the first time you run `lean` or `lake` in the project. No `sudo` was needed. Everything goes into `~/.elan`.

Then I put elan on my PATH (`source ~/.elan/env` does the same) and checked from inside minilib, so the right toolchain got picked:

```bash
export PATH=$HOME/.elan/bin:$PATH
cd lean-minilib
lean --version    # Lean (version 4.36.0, x86_64-unknown-linux-gnu, ...)
lake --version    # Lake version 5.0.0-src+611c117 (Lean version 4.36.0)
```

The first `lean --version` call downloaded `lean-4.36.0-linux.tar.zst` because minilib's `lean-toolchain` says `leanprover/lean4:v4.36.0`.

### Building minilib

I cloned the library and the book into a temp folder outside the repo:

```bash
git clone https://github.com/ccc-lean/lean-minilib.git /tmp/lean_ref/lean-minilib
git clone https://github.com/ccc-lean/lean-minilib-books.git /tmp/lean_ref/lean-minilib-books
cd /tmp/lean_ref/lean-minilib
lake build
```

It finished with `Build completed successfully (80 jobs)` in about 29 seconds. No problems here. The library really is small.

### My own Lake project

The manual suggests `lake new MyProject`, but that generates more files than I need. I wrote three small files by hand.

`lean-toolchain`, the same version as minilib (a different version would force a rebuild or break):

```
leanprover/lean4:v4.36.0
```

`lakefile.toml`:

```toml
name = "week12"
defaultTargets = ["Proofs"]

[[require]]
name = "minilib"
git = "https://github.com/ccc-lean/lean-minilib"
rev = "a5250e12f808e8e19462e22a72360808af56b26c"

[[lean_lib]]
name = "Proofs"
```

I pin `rev` to an exact commit so the build never changes under me if minilib gets updated. My files only `import Minilib.Logic`, not `import Minilib`, so Lake builds just the Logic module instead of the whole library. This is the first build (13 jobs, about 3 seconds). After I added `Quantifiers.lean` it became 15 jobs:

```
✔ [3/13] Built Minilib.Logic (158ms)
✔ [5/13] Built Proofs.Implication (168ms)
✔ [7/13] Built Proofs.AndOr (195ms)
✔ [9/13] Built Proofs.Classical (176ms)
✔ [11/13] Built Proofs (120ms)
Build completed successfully (13 jobs).
```

One trap: a `lean_lib` only builds files that its root file (`Proofs.lean`) imports. If I forgot to import a file, `lake build` would skip it silently and still say "success". So I checked that all three files show up in the build output above.

---

## What I learned, topic by topic

I followed the Logic chapter's order. In the walkthroughs, the block under each tactic is the goal state Lean shows at that point: hypotheses above the line, the thing still to prove after `⊢`. I got these by putting `trace_state` between tactics in a scratch copy.

### 1. Propositions and implication

**The idea.** A proposition (`p : Prop`) is a statement. A proof of `p → q` is a function from proofs of `p` to proofs of `q`. Three tactics handle almost everything:

- `intro h`: the goal is `p → q`. Assume `p`, call it `h`, and now prove `q`.
- `exact e`: "here is the exact proof", and it closes the goal.
- `apply h`: if `h : p → q` and the goal is `q`, it's enough to prove `p`. It works backwards.

**Modus ponens** (`Proofs/Implication.lean`):

```lean
theorem modus_ponens (p q : Prop) (h : p → q) (hp : p) : q := by
  apply h
  exact hp
```

Walkthrough:

```
-- start
h : p → q
hp : p
⊢ q
```

`apply h`: `h` produces a `q` if I give it a `p`, so the goal turns into `p`.

```
h : p → q
hp : p
⊢ p
```

`exact hp`: I already have a `p`, so the goal is closed.

**Chaining** works the same way, just with two `apply`s backwards from the goal:

```lean
theorem chain (p q r : Prop) (h1 : p → q) (h2 : q → r) : p → r := by
  intro hp      -- goal: r      (now hp : p)
  apply h2      -- goal: q      (h2 needs a q)
  apply h1      -- goal: p      (h1 needs a p)
  exact hp      -- done
```

This is `Minilib.imp_trans`. The book writes it as a single function, `fun hp => h2 (h1 hp)`, and that's exactly what the tactics build. You can read the data flow straight off: `hp → h1 → q → h2 → r`. My last proof in that file just calls minilib's theorem directly: `Minilib.imp_trans h1 h2`.

`swap_args` showed me that `intro` takes several names at once (`intro hq hp`), because `q → p → r` is really `q → (p → r)`, a function that returns a function.

### 2. And, Or, Not, Iff

**The idea.**

| Connective | What a proof of it *is* | Build it with | Use it with |
|---|---|---|---|
| `p ∧ q` | a pair (proof of p, proof of q) | `constructor` or `⟨hp, hq⟩` | `rcases h with ⟨hp, hq⟩`, or `h.left` / `h.right` |
| `p ∨ q` | *one* proof, tagged "left" or "right" | `left` / `right`, or `Or.inl` / `Or.inr` | `cases h with \| inl .. \| inr ..` |
| `¬ p` | a function `p → False` | `intro hp` then prove `False` | apply it to a proof of `p` |
| `p ↔ q` | a pair of implications | `constructor` (two goals: `mp`, `mpr`) | `h.mp` / `h.mpr` |

The book makes one point I didn't expect: **And has projections (`.left`, `.right`), but Or doesn't.** With an Or you can't just "grab the p", because maybe it's a q. You have to split into cases. That's why minilib's `or_assoc` is long and `and_assoc` is two lines.

**Swapping an And:**

```lean
theorem and_swap (p q : Prop) (h : p ∧ q) : q ∧ p := by
  rcases h with ⟨hp, hq⟩
  constructor
  · exact hq
  · exact hp
```

After `rcases h with ⟨hp, hq⟩` the pair is unpacked, and `h` is gone:

```
hp : p
hq : q
⊢ q ∧ p
```

`constructor` splits the goal into its two halves:

```
case left
hp : p
hq : q
⊢ q

case right
hp : p
hq : q
⊢ p
```

The `·` bullets focus on one goal at a time, and each `exact` closes one.

**Swapping an Or:**

```lean
theorem or_swap (p q : Prop) (h : p ∨ q) : q ∨ p := by
  cases h with
  | inl hp => right; exact hp
  | inr hq => left; exact hq
```

`cases h` gives two separate worlds. In the `inl` world:

```
case inl
hp : p
⊢ q ∨ p
```

I have a `p`, which is the *right* side of `q ∨ p`, so `right` changes the goal to:

```
case inl
hp : p
⊢ p
```

and `exact hp` finishes. The `inr` world is the mirror image.

**Iff:** `and_comm_iff` proves `p ∧ q ↔ q ∧ p`. `constructor` on an `↔` gives two goals named `mp` (left to right) and `mpr` (right to left), and I reuse `and_swap` for both, once with `p q` and once with `q p`.

**Not as a function:** in `not_or_iff` (De Morgan, Or version), the goal `¬ p` is really `p → False`, so `intro hp` just works on it, and the goal becomes `False`. I didn't need a special "not" tactic. Here's the goal state after `constructor` on the whole iff:

```
case mp
⊢ ¬(p ∨ q) → ¬p ∧ ¬q

case mpr
⊢ ¬p ∧ ¬q → ¬(p ∨ q)
```

**Something I found by comparing with minilib.** minilib proves the distribution law `p ∧ (q ∨ r) ↔ (p ∧ q) ∨ (p ∧ r)` using `em`. The book itself notes that this isn't necessary. I wrote `and_or_distrib` with plain `rcases` instead:

```lean
    rcases h with ⟨hp, hq | hr⟩      -- unpack the And and split the Or in one step
```

and then asked Lean:

```
'Minilib.and_or_distrib_left' depends on axioms: [Minilib.em]
'Week12.and_or_distrib' does not depend on any axioms
```

Same statement, different proofs, different axioms. As the book puts it, depending on an axiom is a property of the *proof*, not necessarily of the statement.

### 3. False, contradiction, and classical logic

**The idea.** `False` has no proofs. So if you somehow hold one, you're in an impossible situation and can prove anything ("explosion"). Two tactics use that:

- `exfalso`: replace whatever the goal is with `False`.
- `contradiction`: close the goal if the hypotheses already clash, e.g. `hp : p` and `hnp : ¬ p`.

```lean
theorem both_ways (p q : Prop) (hp : p) (hnp : ¬ p) : q := by
  contradiction
```

`q` has nothing to do with `p`, and it still works, because the hypotheses are already impossible.

**Intuitionistic vs. classical.** Lean's `Prop` is intuitionistic on its own. Some things that feel obviously true can't be proved without adding excluded middle, `p ∨ ¬ p`. minilib adds exactly that, as `Minilib.em`, and builds proof by contradiction from it:

```lean
-- in Minilib/Logic.lean
theorem by_contra {p : Prop} (h : ¬ p → False) : p := by
  cases em p with
  | inl hp => exact hp
  | inr hnp => exact absurd hnp h
```

**Problem I hit:** in Mathlib you'd write `by_contra h` as a *tactic*. Without Mathlib, Lean says:

```
error: unknown tactic
```

So I use minilib's *theorem* instead, with `apply`:

```lean
theorem dne' (p : Prop) (h : ¬ ¬ p) : p := by
  apply Minilib.by_contra
  intro hnp
  exact h hnp
```

Walkthrough. At the start the goal is just `p`. `apply Minilib.by_contra` says "to get `p`, it's enough to show `¬ p → False`":

```
h : ¬¬p
⊢ ¬p → False
```

`intro hnp` assumes `¬ p`:

```
h : ¬¬p
hnp : ¬p
⊢ False
```

and `h : ¬¬p` is a function `¬p → False`, so `exact h hnp` produces `False`. Done.

**De Morgan, And version.** `¬ (p ∧ q) → ¬ p ∨ ¬ q` is the classic case that needs excluded middle. Knowing "p and q can't both hold" doesn't tell you *which one* fails. So I split on `em p` first:

```lean
theorem not_and_to_or (p q : Prop) (h : ¬ (p ∧ q)) : ¬ p ∨ ¬ q := by
  cases Minilib.em p with
  | inl hp =>
    right
    intro hq
    exact h ⟨hp, hq⟩
  | inr hnp =>
    left
    exact hnp
```

In the `inl` case I know `p` holds:

```
case inl
h : ¬(p ∧ q)
hp : p
⊢ ¬p ∨ ¬q
```

so `p` can't be the one that fails, and `right` picks `¬ q`. After `intro hq`:

```
case inl
h : ¬(p ∧ q)
hp : p
hq : q
⊢ False
```

Now I have both halves, so I build the pair `⟨hp, hq⟩` and feed it to `h`. In the `inr` case, `hnp : ¬p` is already the left side, so `left; exact hnp`.

My last proof, **Peirce's law** `((p → q) → p) → p`, works the same way: split on `em p`. If `p` holds, done. If not, `apply h` asks for a `p → q`, and given a `p` I hit `absurd hp hnp` (I have `p` and `¬ p`, so anything follows).

Lean confirms which proofs are classical:

```
'Week12.contra' does not depend on any axioms
'Week12.both_ways' does not depend on any axioms
'Week12.dne'' depends on axioms: [Minilib.em]
'Week12.not_and_to_or' depends on axioms: [Minilib.em]
'Week12.peirce' depends on axioms: [Minilib.em]
```

The contrapositive (`contra`) needs no axiom. It just runs the function `p → q` "backwards" through `¬ q`. Going the other way, from `¬ q → ¬ p` back to `p → q`, would need `em`.

**minilib's `em` vs. Lean's own classical logic.** The cccbook page does double negation with `Classical.byContradiction`, which is in core Lean. Core also has a `by_cases` tactic, so I wrote the same proof a second way:

```lean
theorem dne_core (p : Prop) (h : ¬ ¬ p) : p := by
  by_cases hp : p
  · exact hp
  · exact absurd hp h
```

It's shorter and needs no minilib. But look at what it costs:

```
'Week12.dne_core' depends on axioms: [propext, Classical.choice, Quot.sound]
'Week12.dne'' depends on axioms: [Minilib.em]
'Classical.em' depends on axioms: [propext, Classical.choice, Quot.sound]
```

Lean's built-in excluded middle is derived from three axioms, including the axiom of choice. minilib's is one axiom and nothing else. The Logic chapter says exactly this, and here I saw it for myself. Same theorem, but `#print axioms` shows which foundation each proof stands on.

### 4. Quantifiers: ∀ and ∃

**The idea.** These are the last piece of minilib's Logic chapter (§10) and of the cccbook's section 02.2. They follow the same "proofs are programs" pattern:

- A proof of `∀ x, P x` is a **function**: give it any `x`, get back a proof of `P x`. So `intro x` works, just like for `→`.
- A proof of `∃ x, P x` is a **pair**: a witness `x` together with a proof of `P x`. You build it with `⟨x, proof⟩` and take it apart with `obtain ⟨x, hx⟩ := h`.

The cccbook uses Mathlib's `use 2` to give a witness. Without Mathlib that's an `unknown tactic`, so I use `refine` with a hole instead:

```lean
theorem exists_square_four : ∃ n : Nat, n * n = 4 := by
  refine ⟨2, ?_⟩
  decide
```

`refine ⟨2, ?_⟩` fills in the witness and leaves the proof part as a hole `?_`. The goal becomes:

```
⊢ 2 * 2 = 4
```

That's plain arithmetic on concrete numbers, so `decide` just computes it.

**Using an ∃ you already have:**

```lean
theorem exists_weaken (α : Type) (P Q : α → Prop)
    (hpq : ∀ x, P x → Q x) (h : ∃ x, P x) : ∃ x, Q x := by
  obtain ⟨x, hx⟩ := h
  exact ⟨x, hpq x hx⟩
```

After `obtain`, the existential is gone and I hold an actual witness:

```
hpq : ∀ (x : α), P x → Q x
x : α
hx : P x
⊢ ∃ x, Q x
```

Now `hpq x hx : Q x`, so the same `x` works as the witness for `Q`. Note how `hpq x` is just function application. The `∀` really is a function.

**Order matters.** The cccbook makes a point I liked: `∀ n, ∃ m, m > n` and `∃ m, ∀ n, m > n` look almost the same, but one is true and one is false. The first says "every number has a bigger one" (take `m = n + 1`). The second says "one number is bigger than all numbers", including itself. So I proved the first and *disproved* the second:

```lean
theorem not_exists_biggest : ¬ ∃ m : Nat, ∀ n, m > n := by
  intro h
  obtain ⟨m, hm⟩ := h
  exact Nat.lt_irrefl m (hm m)
```

`intro h` (remember `¬` is `→ False`):

```
h : ∃ m, ∀ (n : Nat), m > n
⊢ False
```

`obtain` pulls out the supposed biggest number:

```
m : Nat
hm : ∀ (n : Nat), m > n
⊢ False
```

Then I feed `m` itself into `hm`. `hm m : m > m`, and `Nat.lt_irrefl m` says that's impossible.

**Negation and quantifiers.** `¬ ∃ x, P x ↔ ∀ x, ¬ P x` (`not_exists_iff`) needs no axiom. Both directions just move a function around. The other one, `¬ ∀ x, P x → ∃ x, ¬ P x`, needs excluded middle. Knowing "not every x works" doesn't hand you a *specific* failing x. minilib already proves it, so I just call `Minilib.not_forall.mp h`. Lean agrees:

```
'Week12.not_exists_iff' does not depend on any axioms
'Week12.not_exists_biggest' does not depend on any axioms
'Week12.counterexample' depends on axioms: [Minilib.em]
```

### Trying the cccbook examples without Mathlib

The cccbook assumes Mathlib. I don't have it, so I ran its tactics in my project to see what core Lean plus minilib can do:

| From the cccbook | Result here | What I use instead |
|---|---|---|
| `use 2` | `unknown tactic` | `refine ⟨2, ?_⟩` or `exact ⟨2, rfl⟩` |
| `tauto` | `unknown tactic` | prove it by hand with `intro` / `apply` |
| `push_neg at h` | `unknown tactic` | `Minilib.not_forall.mp h` |
| `by_contra h` | `unknown tactic` | `apply Minilib.by_contra` |
| `p ∧ q ↔ q ∧ p := by simp` | `simp made no progress` | `and_comm_iff` (proof 8) |
| `by_cases hp : p` | works | uses Lean's classical axioms (see above) |
| `obtain ⟨n, hn⟩ := h` | works | |
| `Classical.byContradiction h` | works | |
| `exact?` | works: `Try this: exact Or.symm (Or.inr hp)` | handy for finding a lemma name |

One more thing I found: the page's example `(p q : Prop) : (p → q) → (q → r) → p → r := by tauto` never declares `r`. In my project Lean didn't complain about `r`, because `autoImplicit` is on by default and it quietly turned `r` into `r : Sort ?u`. The only error was `tauto` itself. minilib turns that off (`set_option autoImplicit false`) for exactly this reason: a typo should be an error, not a silently invented variable.

---

## Tactic cheat sheet

| Tactic | What it does | Tiny example |
|---|---|---|
| `intro h` | goal `p → q` (or `¬ p`): assume `p` as `h`, goal becomes `q` (or `False`) | `intro hp` |
| `exact e` | close the goal with a term of exactly that type | `exact hp` |
| `apply h` | `h : p → q`, goal `q` becomes goal `p` | `apply h2` |
| `constructor` | split `p ∧ q` or `p ↔ q` into two goals | `constructor` |
| `cases h with` | split `h : p ∨ q` into `inl` / `inr` cases | `cases h with \| inl hp => .. \| inr hq => ..` |
| `rcases h with pat` | unpack nested And/Or in one go | `rcases h with ⟨hp, hq \| hr⟩` |
| `left` / `right` | prove `p ∨ q` by proving one side | `left; exact hp` |
| `exfalso` | change the goal to `False` | `exfalso; exact h` |
| `contradiction` | close the goal if the hypotheses clash | with `hp : p`, `hnp : ¬p` |
| `apply Minilib.by_contra` | proof by contradiction (goal `p` becomes `¬p → False`) | then `intro hnp` |
| `cases Minilib.em p with` | excluded middle: split into `p` / `¬ p` | see `peirce` |
| `by_cases hp : p` | core's excluded middle (Lean's own axioms) | see `dne_core` |
| `refine ⟨x, ?_⟩` | prove `∃` by giving the witness `x`, leaving the proof as a goal | `refine ⟨2, ?_⟩` |
| `obtain ⟨x, hx⟩ := h` | unpack `h : ∃ x, P x` into a witness and its proof | `obtain ⟨m, hm⟩ := h` |
| `rfl` / `decide` | close a goal by computation | `decide` on `2 * 2 = 4` |
| `exact?` | search for a lemma that closes the goal | prints `Try this: ...` |
| `·` | focus on the next goal | `· exact hq` |
| `trace_state` | print the current goals (debug only) | I used it to get these walkthroughs |

---

## How I used AI

I did this week with Claude Code. The real prompt was one message: I attached the assignment brief (`prd.md`; the full text is in [PROMPTING.md](PROMPTING.md)) and wrote

> see it and execute the tasks

That was it. There was no separate prompt per topic. The brief says to install Lean, build minilib, follow the Logic chapter, write at least 10 proofs with no `sorry`, and explain everything here. The agent did the install, read the book, wrote the proofs, and ran the compiler. I'm not going to invent per-topic prompts that never happened.

**What it got right**

- It read the Logic chapter before writing anything and followed its order. Several proofs mirror minilib's own (`chain` = `imp_trans`, `contra` = `contraposition`, `not_or_iff` = `demorgan_or`).
- Before writing the proofs, it compiled a small test file that used every tactic the brief names, so it could see which ones exist without Mathlib. That way the problems showed up before any real proof depended on them.
- It kept my theorems in a `Week12` namespace and wrote `Minilib.` in front of library names instead of `open Minilib`, and it tested that choice too (see below).
- All 16 proofs in the first round compiled on the first `lake build`. I'm not hiding a list of failed attempts. There weren't any for those files.
- Later I sent a second prompt: the two cccbook links with no other instructions. The agent read them, saw that quantifiers were missing, and tested each cccbook tactic in my project before using any (the table above). Then it added `Quantifiers.lean` and `dne_core`. Those 8 new proofs also compiled first time.

**What the compiler caught (from deliberate test files)**

- `by_contra h` as a tactic: `error: unknown tactic`. That tactic is Mathlib's. The fix was `apply Minilib.by_contra`.
- `open Minilib` and then using `and_comm`:
  ```
  error: Ambiguous term
    and_comm
  Possible interpretations:
    _root_.and_comm : p ∧ q ↔ q ∧ p
    Minilib.and_comm : p ∧ q ↔ q ∧ p
  ```
  minilib redefines names that are already in core, so opening the whole namespace causes clashes.

**What it got wrong**

- The comment at the top of `Classical.lean` listed `rcases` as one of the tactics used, but that file never uses it. The compiler can't catch a wrong comment. The code-review pass did, and I fixed it.
- Its first attempt to install elan downloaded the installer and ran it in one command. The agent's own safety check blocked that, so it downloaded the script, checked where it fetches from, and ran it as a separate step.

**What the compiler can't catch**

Whether a proof is the one I *meant*. Lean happily accepted minilib's `em`-based distribution law. Only `#print axioms` showed it used an axiom it didn't need. Compiling proves the statement is true. It doesn't tell you the proof is the simplest one, or that the comments next to it are right.

My takeaway on AI + Lean: it's a really good pairing, because the AI can be confidently wrong and the compiler doesn't care how confident it sounds. Anything that compiled, I trust. Anything the AI *said* about a proof (like which axioms it needs), I checked with Lean.

---

## Takeaways

- A proof is a program. `→` is a function, `∧` is a pair, `∨` is a tagged choice, `¬ p` is `p → False`.
- Tactics build that program for you, and the goal display shows what's still missing. Reading the goal before and after each tactic is how you learn them.
- Some things need classical logic (excluded middle) and some don't. `#print axioms` tells you which, per proof.
- Without Mathlib you have only core tactics. When one is missing, a library theorem plus `apply` usually does the same job.
- Watch out for name clashes, and pin your dependency to a commit.

## Check myself

1. **Why does `intro` work on a goal like `¬ p`?**
   Because `¬ p` is defined as `p → False`. It's an implication, so `intro hp` assumes `p`, and the goal becomes `False`.

2. **Why can you write `h.left` for `h : p ∧ q`, but not anything similar for `h : p ∨ q`?**
   An And holds both proofs, so you can take either one out. An Or holds only one, and you don't know which, so you have to `cases` it and handle both possibilities.

3. **Which of these needs excluded middle: `(p → q) → (¬q → ¬p)` or `¬(p ∧ q) → ¬p ∨ ¬q`?**
   Only the second. The contrapositive is just function composition. For De Morgan's And version you have to decide whether `p` holds before you know which side of the Or to pick.

4. **`by_contra h` gives "unknown tactic". Why, and what do you write instead?**
   That tactic comes from Mathlib, which this project doesn't use. Write `apply Minilib.by_contra`, then `intro h`.

5. **`∀ n, ∃ m, m > n` is true but `∃ m, ∀ n, m > n` is false. How do you prove the second one is false?**
   Assume it, `obtain` the "biggest" `m`, then apply its `∀` to `m` itself. That gives `m > m`, which `Nat.lt_irrefl` rules out. (And to check whether any proof relies on an axiom, run `#print axioms`.)

---

## Running it

```bash
lake build
```

The first run downloads Lean 4.36.0 (if elan doesn't have it yet) and fetches minilib at the pinned commit into `.lake/`, then builds `Minilib.Logic` and the four proof files (15 jobs). "Build completed successfully" means every proof was checked. If a proof were wrong, the build would fail and point at the line. To see which axioms a proof uses, put `#print axioms Week12.peirce` after `import Proofs` in a scratch file and run `lake env lean` on that file.
