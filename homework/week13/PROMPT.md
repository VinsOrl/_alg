
Work in the algorithm_115 repo, directory week13/. Build a small Lean 4 project: "Lambda Calculus in Lean" (redo untyped lambda calculus, with proofs).

Rules (follow strictly):
- Use the /ponytail skill when coding and the /code-review-skill skill when reviewing code.
- Consult /advisor whenever you hit a problem, when a task or the whole project is done, and before each next step. The advisor only checks and commands; you do the work.
- Keep everything simple. No over-engineering, no extra frameworks, no Mathlib unless truly needed.
- Put all reports, findings and questions in .md files. Your text replies must be 1-2 lines telling me which .md to read.
- Git: commit/push as me (GitHub: VinsOrl).

Step 0 – Reference
Read https://github.com/ccc115a/alg/tree/main/_more/homework/week14-lean (clone the repo if the fetch fails). Copy its folder layout, lakefile style, toolchain pin and README style. Write what you learned in week13/NOTES.md.
also for another information https://github.com/ccc-lean/minimath

Step 1 – Spec
Create week13/SPEC.md first: goals, file layout, milestones, and "done" criteria. Keep it under 1 page. Then follow it.

Step 2 – Project (week13/lambda-lean/)
Set up with lake new or by hand, pinned toolchain, lake build must pass with zero sorry.
Milestones, in order, one Lean file each:
1. Syntax.lean – de Bruijn terms: var / lam / app. Shift and substitution.
2. Reduction.lean – single-step β-reduction and its multi-step closure. A few worked examples (identity, K, S, omega does not normalize).
3. Church.lean – Church numerals, succ, add, mul, true/false/ite, and prove add 2 3 ⇝* 5 and similar by computation.
4. Theorems.lean – prove: β-step preserves closedness (or well-scopedness); reduction is transitive/reflexive; the diamond property for parallel reduction. Church–Rosser is a stretch goal and only attempted if the rest is done.
Add a Main.lean or #eval demos so the project shows something runnable.

Step 3 – Docs
week13/lambda-lean/README.md: what it is, how to build (lake build), what is proven, what is not. writing style following the other weeks explanation

Step 4 – Quality gates
- Run /code-review-skill over the Lean code and fix the issues.
- Run /security-audit to check the project is safe enough (no secrets, no unsafe scripts, pinned dependencies) and fix what needs fixing.
- Consult /advisor, then commit with clear messages and push.

Final reply: 1-2 lines pointing me to week13/README.md

