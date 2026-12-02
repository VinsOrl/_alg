Task: Week 12 assignment for Modern Software Engineering: "Use AI and minilib to learn Lean math proofs." Do it in the week12 folder.

Setup
- Work in the VinsOrl/_se repo, in the week12 folder at the repo root. Create it if missing. Don't touch other weeks.
- Use /ponytail when coding. Keep everything simple, no over-engineering.

References (read them yourself; clone repos to a temp dir outside the repo, e.g. /tmp/lean_ref):
- https://github.com/ccc-lean/lean-minilib/
- https://ccc-lean.github.io/lean-minilib-books/book/html/Logic.html
- https://lean-lang.org/install/manual/

Steps
1. Install Lean 4 via elan, following the install manual. Check with `lean --version` and `lake --version`. Don't use sudo unless it is truly needed; if it is, say so in NOTES.md.
2. Clone lean-minilib to /tmp/lean_ref. Read its README and the Logic chapter of the book. Build it with `lake build` and confirm it compiles.
3. Create a small Lake project in week12/ that depends on or copies what it needs from minilib. Keep it minimal.
4. Learn by doing, following the Logic chapter in order:
   - propositions and implication (intro / apply / exact)
   - And, Or, Not, Iff (constructor / cases / rcases / left / right)
   - False, contradiction, by_contra, classical logic
   - At least 10 proofs total, easy to harder. Each must compile with no `sorry`.
   Put the proofs in week12/Proofs/*.lean (one file per topic is enough). Add short comments in the code.
5. Write ALL explanations in week12/README.md. This is the main deliverable.
   - First, read the READMEs of week7 and week10 (and any other week folder) in this repo. Match their style, structure, heading levels and tone, so week12 looks like it belongs with them.
   - Write it detailed and humanized: natural, first-person, like a student explaining what they learned to a friend. No stiff textbook voice, no filler, no AI-sounding phrases ("delve", "leverage", "it's important to note", "in conclusion"). Use the /humanize skill if it's available; otherwise do a manual pass for the same effect.
   - Explain things in depth, with a small example for each idea. Suggested sections (adapt to match the other weeks):
     * Overview: what Lean and minilib are, and why proofs can be treated like programs
     * Setup: how I installed Lean and built minilib, with the exact commands and any problems I hit
     * What I learned, topic by topic, following the Logic chapter. For each topic: the idea in plain words, the Lean code, and a line-by-line walkthrough of how the proof works (what the goal looks like before and after each tactic)
     * Tactic cheat sheet: a table of tactic, what it does, and a tiny example
     * How I used AI: the real prompts I used for each topic, what the AI got right, what it got wrong, and what the Lean compiler caught. Be honest and specific.
     * Takeaways and 3-5 self-check questions with short answers
     * How to run it: `lake build`
   - Do not invent content that is not in the sources or in what you actually did.
6. Do not create any other explanation files. Everything explanatory goes in README.md.

Process
- Consult /advisor when you hit a problem, when the task is done, and before each next step. Advisor only checks and commands; you do the work.
- When done, run /code-review-skill on the .lean files and /security-audit on the week12 folder, and fix what needs fixing.
- Put any findings, blockers or questions in week12/NOTES.md, not in chat.

Git
- Commit on main as me (GitHub: VinsOrl).
- Do not commit .lake/ or build output; add a .gitignore in week12 if needed.
- Commit message: "week12: learn Lean proofs with minilib". Then push.

Your text reply must be 1-2 lines telling me to read week12/README.md (and NOTES.md if it exists).
