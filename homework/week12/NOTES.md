# Week 12 — Notes

Findings, blockers and deviations from the brief. The explanations are all in README.md.

## Deviations from the brief

- **Repo:** the brief says to work in `VinsOrl/_se`. This folder lives in `VinsOrl/_alg` (homework/week12, next to prd.md), which is where earlier weeks were redone, so the work is here.
- **`/humanize`:** no humanize skill is installed. I did a manual pass on README.md instead: first person, plain words, no filler phrases.
- **`/advisor`:** used as the advisor tool (no slash command exists). It was consulted twice: once before writing anything and once at the end. It was not consulted before every single step. The second check found mistakes in the README's AI section, which were fixed in a follow-up commit.
- **Per-topic prompts:** none existed. The only prompt was the attached prd.md plus "see it and execute the tasks". The README says so.
- **Commit attribution:** no Co-Authored-By or Claude lines, as the brief and earlier weeks require.
- **prd.md** is not committed, the same as week11. Its text is published as PROMPTING.md, which I uploaded myself.

## Setup facts

- **No sudo needed.** elan installs into `~/.elan`.
- **elan install:** the first attempt downloaded the installer from the raw GitHub URL and ran it in one command, and the agent's safety check blocked it. I then downloaded `elan-init.sh` on its own, checked that it only fetches from `github.com/leanprover/elan/releases`, then ran it with `-y --default-toolchain none`.
- **Toolchain:** Lean 4.36.0, Lake 5.0.0, elan 4.5.0.
- **minilib:** pinned to commit `a5250e12f808e8e19462e22a72360808af56b26c`. A full `lake build` of minilib took 80 jobs in about 29 s. week12 builds only `Minilib.Logic` plus the 3 proof files (13 jobs, about 3 s).

## Findings

- The `by_contra` *tactic* is Mathlib-only, so it gives `unknown tactic` here. Workaround: `apply Minilib.by_contra`.
- `open Minilib` makes `and_comm` (and other names) ambiguous with core. My code uses a `Week12` namespace and the `Minilib.` prefix.
- `Minilib.and_or_distrib_left` depends on `Minilib.em`. My `Week12.and_or_distrib` proves the same statement with no axioms.

## Extra references (follow-up)

- The two cccbook2026 pages were read after the first push. The "用 Lean 學 AI 數學證明" landing page is a table of contents for a book, with no code or commands. "用 Lean 學數學" ch. 2 (02.1–02.4) and 01.3 (setup) were read.
- What was added: `Proofs/Quantifiers.lean` (7 proofs on ∀/∃, which minilib Logic §10 also covers but the first round had skipped) and `dne_core` in `Classical.lean` (core `by_cases`, for comparing axioms). Total is now 24 proofs.
- The cccbook assumes Mathlib. `use`, `tauto` and `push_neg` give `unknown tactic` here, and `simp` makes no progress on `p ∧ q ↔ q ∧ p`. `by_cases`, `obtain`, `exact?` and `Classical.byContradiction` work in core.
- **Possible bug in the source:** the 02.3 example `(p q : Prop) : (p → q) → (q → r) → p → r := by tauto` never declares `r`. With default `autoImplicit` it gets auto-bound as `r : Sort ?u`. With minilib's `autoImplicit false` it would be an error.
- 01.3 suggests the Mathlib `lake exe cache get` route. It isn't needed here, because this project doesn't use Mathlib.

## Reviews

- **code-review-skill:** it has no Lean guide, so I used its general checklist (correctness, naming, comments, reuse). One fix: the `Classical.lean` header listed `rcases`, which that file doesn't use. Otherwise no issues. Build has no warnings and no `sorry`.
- **security-audit (focused, guidance mode):** no findings. The git dependency is pinned by full SHA. minilib's config is declarative `lakefile.toml`, not executable `lakefile.lean`. The proofs do no IO and contain no `#eval`. No secrets or personal data. `.lake/` is git-ignored.

## Open questions

None.
