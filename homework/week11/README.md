# Week 11 — Theory of Computation: What Machines Can and Can't Do

Every program you write runs on some kind of machine. This week asks what the simplest machine that can solve a given problem looks like, and whether some problems can't be solved by any machine at all.

The answer to the second question is yes. Some problems have no program that solves them, and that has been proven. The week builds up to that result one machine at a time, from a tiny state machine to the Turing machine. Then it looks at problems that can be solved but get extremely slow (P vs NP).

The class material is [ccc115a/alg](https://github.com/ccc115a/alg), folder `04-理論/01-計算理論`. It has two parts:

- **Part A**, the main folder: finite state machines, grammars, lambda calculus, Turing machines, and five small interpreters.
- **Part B**, the `_book/` folder: a six-chapter story book, *Math, Language, Machines and Programs*, that runs from Hilbert to Cook.

Ten of the small example programs are copied into `code/` unchanged, so you can run them:

```bash
cd code/finiteStateMachine && python3 even0.py
```

The Chinese version of these notes is in [computational_theory.md](computational_theory.md). Problems found in the source, the code review and the security notes are in [NOTES.md](NOTES.md).

## AI usage

These notes were written with AI assistance (Claude Code). Every output shown here comes from actually running the code, not from the source's own README. Where the source was unclear or contradicted itself, the notes say so.

---

## The big picture: a ladder of machines

The course arranges computing models as a ladder. Each step can recognize more languages than the one below it:

| Type | Grammar | Rule shape | Machine | Example |
|---|---|---|---|---|
| 0 | Unrestricted | α → β | Turing machine | anything computable |
| 1 | Context-sensitive | αAβ → αγβ | Linear bounded automaton | aⁿbⁿcⁿ |
| 2 | Context-free | A → γ | Pushdown automaton | aⁿbⁿ |
| 3 | Regular | A → aB, A → a | Finite state machine | a\*, aⁿbᵐ |

This is the **Chomsky hierarchy**. Each grammar type matches one type of machine. `a*` (any number of a's) needs almost no memory. `aⁿbⁿ` (the same number of a's and b's) needs you to count, and a plain state machine can't count. That's why compilers have two layers. The lexer, which splits code into tokens, is a finite state machine. The parser, which checks the structure, is a context-free grammar.

The main README lists three big ideas that come back all week:
- the **halting problem** can't be solved;
- a **universal Turing machine** can simulate any other Turing machine;
- by the **Church–Turing thesis**, lambda calculus and Turing machines have exactly the same power.

(The file `_doc/語言和機器能力相同.md`, "languages and machines are equally powerful", is empty in the source. `_doc/_book.md` only contains two chat links, so there was nothing to summarize from either.)

---

## Finite state machines — memory is just "which state am I in"

A finite state machine (FSM) reads input one character at a time. Its only memory is the state it's currently in. After each character, it looks up the next state in a table. When the input runs out, it checks one thing: did I end in an accepting state?

Formally it has five parts:
- a set of states (Q)
- an alphabet (Σ)
- a transition function (δ)
- a start state (q₀)
- a set of accepting states (F)

A **DFA** has exactly one move for each (state, character) pair. An **NFA** can have several possible moves, or even moves that read nothing. Any NFA can be converted into an equivalent DFA, so the two are equally powerful. Regular expressions, FSMs and regular grammars all describe the same set of languages.

**Example:** does a binary string contain an even number of 0s? Two states are enough:

```
s1 --0--> s2      s1 --1--> s1
s2 --0--> s1      s2 --1--> s2       start = accept = s1
```

`s1` means "even number of 0s so far" and `s2` means "odd". A 1 doesn't change anything, and a 0 flips you to the other state. Running `even0.py`:

```
010: True      101: False      10100: False      1010010: True
```

The code is under 20 lines. The transition table is a Python dict with keys like `'s1,0'`, and `accept()` walks the string through it. If it ever hits a pair with no entry, the string is rejected.

**Why it matters:** lexers, network protocols like TCP, digital circuits and game AI all use FSMs. The limits matter just as much. An FSM **cannot** recognize aⁿbⁿ, because it would need an unlimited counter. It can't check balanced parentheses either, because that needs a stack. Both of those problems force you one step up the ladder.

---

## Grammars — the other side: generating strings

An FSM *recognizes* strings. A grammar *produces* them. A grammar is a set of rewrite rules. You start from the symbol `S` and keep replacing the left side of a rule with its right side. When only terminal symbols (real characters) are left, you have a valid string.

`grammar.py` does this randomly. It finds the first nonterminal it has a rule for, swaps in a random right side, and stops once everything is lowercase.

- `S → a S b | a b` produces aⁿbⁿ. One real run: `S → a S b → a a b b`.
- A small English grammar (`S → NP VP`, `NP → D N`, `N → dog | cat`, …) produced `the cat eat the cat`. The grammar has no verb agreement, so it can say "eat" but never "eats".
- aⁿbⁿcⁿ needs context-sensitive rules. The chain `C B → C Z → W Z → W C → B C` swaps a C and a B, but only when they sit next to each other in that order. That "only in this context" condition is what makes it Type 1.
- Arithmetic: `E → T | T + E | …`, `T → N | ( E )`.

The README also covers parsing. **LL(1)** (top-down, recursive descent) can't handle left recursion. **LR(1)** (bottom-up, shift-reduce) has tables that are hard to build. An **ambiguous** grammar lets `2 + 3 * 4` mean either 20 or 14. You can fix that by rewriting the grammar, adding operator precedence, or using a GLR parser.

**Why it matters:** C, Java, Python, JSON and SQL are all defined by grammars. A parser is basically a pushdown automaton.

---

## Lambda calculus — computing with nothing but functions

Alonzo Church invented this in 1936. It has only three kinds of expression:

```
x            a variable
λx.M         a function (with parameter x and body M)
(M N)        apply function M to argument N
```

That's the whole language. It has no numbers, no booleans and no loops. Computing happens through one move, **β-reduction**: plug the argument into the function body. Everything else gets built out of functions. This is called **Church encoding**:

- **Booleans:** `TRUE = λx.λy.x` picks the first option, `FALSE = λx.λy.y` picks the second, and `IF c x y` is just `c x y`.
- **Numbers:** `n` means "apply f n times". `TWO = λf.λx.f(f x)`. On top of that you get `SUCC`, `ADD`, `MULT`, `POWER`, `PRED`, `SUB`, `IS_ZERO` and `LEQ`.
- **Lists:** `CONS / CAR / CDR`, which are pairs, built from closures.
- **Recursion:** a function with no name can't call itself. The **Y combinator** fixes that, because `Y(F) = F(Y(F))`. It hands a function a copy of itself.

Python's `lambda` is close enough to run all of this directly. Running `code/lambda/lambdaCalculus.py`:

```
PLUS(TWO, THREE) = 5
MULT(TWO, THREE) = 6
POWER(TWO, THREE) = 8
factorial(5) = 120      ← recursion through the Y combinator
```

The folder has three versions: short (77 lines), full (219) and an interpreter (187). The README says 188 for the interpreter, which is close enough. `03-interpreter/lambda.py` is a real lambda-calculus interpreter. It tokenizes, builds a tree with a recursive-descent parser, and evaluates **lazily** (call-by-name), so arguments aren't computed until they're needed. When a substitution would capture a variable name, it renames that variable first (α-conversion).

**Why it matters:** this is where functional programming comes from. The line runs Lisp → Scheme → ML/Haskell → closures in Python and JS. It also shows that functions alone are enough to compute anything.

---

## Turing machines — an FSM with a notebook

Take a finite state machine and give it an infinite tape it can read, write, and move along in both directions. That's a Turing machine. Each rule says: "in state q, reading symbol a: switch to state p, write b, move left or right."

**Example:** recognizing aⁿbⁿcⁿ, the language the grammar above needed context-sensitive rules for. The machine's plan:

1. Cross out an `a`.
2. Run right to the first `b` and mark it `x`.
3. Keep going to the first `c` and mark it `x`.
4. Run back to the start and repeat.
5. If only x's are left, accept.

Running `TuringMachine.py`:

```
: True      ab: False      abtt: False      abc: True      aabbc: False      aabbcc: True
```

Two things don't match what the source says:

- The README claims the empty string gives `False`. It actually gives `True`, because the rule `0,_ → 3` accepts right away. The `run.md` file and the book chapter agree with the actual output, so the README is the odd one out.
- I tried a few extra strings with the same rule table. `aabcbc` is **accepted**, even though it isn't aⁿbⁿcⁿ. State 1 skips over x's, so it can pair an `a` with a `b` from a later block. (`abcabc`, `aabbbcc` and `aabbccc` are correctly rejected.) So the machine is close, but not exact.

A DFA only moves forward and never writes. A Turing machine moves both ways and writes. That one difference takes you from regular languages to everything computable. Adding extra tapes makes a Turing machine faster, but not more powerful.

### The halting problem

Can you write a program `H(M, w)` that tells you whether any program M halts on input w? **No.** Here's the proof:

1. Suppose H exists.
2. Build a program P. P asks H about itself, then does the opposite: if H says "P halts", P loops forever; if H says "P loops", P halts.
3. Ask: does P(P) halt? Either answer contradicts what H predicted. So H can't exist.

The same chapter mentions the **Entscheidungsproblem** (is there an algorithm that decides whether any mathematical statement is true?). The answer is no. It also states the **Church–Turing thesis**: anything computable can be computed by a Turing machine. That thesis can't be proven, because "computable" has no definition outside these models, but it's universally accepted.

A **universal Turing machine** reads the description of another machine and simulates it. That's the idea of *software*: one machine running any program. The history runs from the Turing machine (1936) to the von Neumann architecture (1945) to the computer on your desk.

The README ends with a complexity table, covered properly in Part B chapter 6: P (sorting, search), NP (travelling salesman), PSPACE (games), EXPTIME (chess-like games).

---

## Interpreters — the theory, made practical

The `interpreter/` folder has five interpreters, one for each style of language:

| Interpreter | Style | Key trick |
|---|---|---|
| `basic/` | imperative, line numbers | a program counter `pc`, regex parsing, `eval()` with builtins removed |
| `js0i/` | JavaScript | Pratt parser for operator precedence, scope chain, control flow via exceptions |
| `lisp/` | functional | S-expressions ("code is data"), environment as a dict, closures |
| `prolog/` | logic | **unification** and **backtracking** |
| `py0i/` | Python | its own hand-written lexer/parser (`ast.py`) plus a tree-walking evaluator |

All five follow the same pipeline: source → tokens → parser → tree → evaluator → output. They also share three design ideas:
- an **environment chain**: look a variable up here, and if it isn't found, ask the parent scope;
- **signals** for break/continue/return;
- **closures**: a function remembers the environment it was created in.

The example files differ from folder to folder:
- BASIC: hello, sum (1 to 100 = 5050), fib, gcd, guess.
- JS: `factorial.js`.
- Lisp: `(print (factorial 5))`.
- Prolog: fact, family, hanoi, member, quicksort.
- Python: fact, hello.

Both `js0i/test.sh` and `py0i/test.sh` try running the interpreter **on itself**. A note in `js0i/_doc/` records a parser bug that once broke the JS self-test, along with a proposed fix. I didn't run the interpreters, so I can't say whether that fix landed.

**How it ties to the theory:** an interpreter reads a description of a program and runs it. That's exactly what the universal Turing machine does, just in software. (The top-level README doesn't actually list this folder; linking it to the theory is my reading of the course, not something the source says.)

---

## Part B — the story book, from Hilbert to Cook

### 1. Hilbert's question: can a machine prove every theorem?

In 1900 David Hilbert listed 23 big open problems. Problem 2 asked whether arithmetic's axioms are consistent. In programming terms: **can we write a program that proves every true statement of arithmetic, automatically?** His 1920 program asked mathematics to be formal, complete, consistent, conservative and decidable.

The chapter shows what "mechanical proof" looks like using **modus ponens** (from P and P ⇒ Q, conclude Q). `inference.py` starts with the facts `A, B` and the rules `A=>E, B=>F, E&F=>H`. It derives E, then F, then H. An animal knowledge base works the same way: "flies + lays eggs + long legs" gives "bird", which then gives "ostrich".

The book also points out a limit. This forward chaining can only produce individual facts. It can't derive general laws like De Morgan's. For those you need axioms. Gödel, Church and Turing each answered Hilbert's question in a different field, and all three answers were **no**.

### 2. Gödel: no, not once arithmetic is involved

First, **Russell's paradox**. Take A = {x | x ∉ x}, the set of all sets that don't contain themselves. Is A in A? If it is, the definition says it shouldn't be, and if it isn't, the definition says it should be. The barber version: a barber shaves everyone who doesn't shave himself, so who shaves the barber? The paradox broke naive set theory. Set theory was then rebuilt on first-order logic as **ZFC**.

- **Completeness theorem (1929):** the book puts it as "in first-order logic over ZFC, every valid statement can be proven". Hilbert's dream looked within reach.
- **Incompleteness theorem (1931):** add arithmetic (the **Peano axioms**), and any consistent system has a statement it can neither prove nor disprove. Arithmetic lets the system *talk about its own proofs*, and that self-reference is what breaks it.

`provable.py` sketches the question in a few lines. `prover.py`, a first-order resolution prover borrowed from another project, reports that test cases `[0, 1, 4, 8]` lead to contradictions, which means the claims they test are provable.

*Unclear in the source:* the book's "case 2.1 / 2.2" argument for incompleteness is too compressed to follow. Its "completeness in ZFC" wording also can't be checked from the source alone. I've passed both on as written.

### 3. Church: functions, and a question nobody can answer

This chapter covers the same lambda calculus as Part A, plus the two rewrite rules: **α-conversion** (rename a variable) and **β-reduction** (substitute an argument). The code grows step by step: `bool.py → if.py → logic.py → numerial.py → list.py → ycombinator.py`. Each file adds to the previous one, ending with RANGE, MAP, FACTORIAL and FIBONACCI, all checked with `TEST/ASSERT`.

`zcombinator.py` covers a Python detail. Python evaluates arguments eagerly, so the textbook Y combinator recurses forever. The fix is the **Z combinator**, which wraps one more `lambda` around the self-application to delay it.

Church also proved (his Theorem XIX) that no program can decide whether two lambda expressions are equivalent. In plain words: **you can't write a program that checks whether two functions do the same thing.** `fequal.py` shows why the obvious approach fails. If you run both functions and compare the results, you hang as soon as one of them never stops. The book says this was the first problem proven unsolvable, a little before the halting problem.

### 4. Turing: the machine and the halting proof in code

This chapter covers the same FSM and Turing machine material as Part A, with a few extras:
- An FSM used as a translator (not just an acceptor) also needs an output function.
- Church supervised both Kleene, who invented finite state machines, and Turing.
- The halting proof is written as Python-ish code: `isHalt(code, data)` plus a troublemaker `U(code)` that does the opposite of whatever `isHalt` predicts.

`halt.py` shows why "just run it and see" doesn't work. `halt(f2, 1000)` takes 1000⁴ steps. It *will* halt, but from the outside you can't tell "slow" from "never". Real computers are Turing machines with finite memory, so anything a Turing machine can't solve, your laptop can't solve either.

### 5. Chomsky: grammars meet machines

This chapter covers the same hierarchy as Part A. **BNF**, which Backus and Naur created for ALGOL, appeared at about the same time as Chomsky's generative grammar. The book points out that `grammar.gen()` works like FSM transitions and Hilbert-style inference: find a left side, replace it with a right side, repeat.

A neat detail: the Type 3 rule `A → aB` reads exactly as "in state A, on input a, go to state B". That's why regular grammars and FSMs are the same thing.

The chapter ends on a warning. Even Type 0, the full Turing machine, can't recognize every language, because the halting problem and lambda equivalence are unsolvable.

### 6. Cook: problems you *can* solve but maybe never in time

Now the question changes from *can* a problem be solved to *how fast*.

- **P** is the set of problems a normal (deterministic) Turing machine solves in polynomial time.
- **NP** is the set of problems a **nondeterministic** Turing machine solves in polynomial time. Equivalently, if someone hands you an answer, you can *check* it in polynomial time.
- A nondeterministic machine can be pictured two ways: it tries every branch at once, or at every fork it asks an oracle which way to go.
- **Reduction** means turning problem A into problem B, solving B, and turning the answer back (`a2b → b → b2a`). If B is easy, A is easy too.

**Cook–Levin theorem:** SAT (can this boolean formula ever be true?) is **NP-complete**. Cook described a nondeterministic Turing machine with three families of boolean variables:
- `T(i,j,k)`: is cell i holding symbol j at step k?
- `H(i,k)`: is the head on cell i at step k?
- `Q(q,k)`: is the machine in state q at step k?

He then wrote the machine's rules as constraints on those variables. Both the variables and the constraints are polynomial in size. So "can this machine find an answer?" turns into "can this giant formula be satisfied?" If you could solve SAT fast, you could solve every NP problem fast.

**Examples:**
- `sat.py` tries all 2ⁿ assignments. `(x or y) and (not x or not z) and x and y` is satisfied by `[1,1,0]`. `x and not x and …` fails all 8 assignments.
- `queen8.py` reduces 8-queens to **integer programming** with one rule: each row, column and diagonal holds at most one queen. A solver (`mip`) finds a board.
- The integer programming folder also has knapsack, 2D packing and TSP, all written the same way.

**Why it matters:** checking an answer is fast, but finding one currently takes something like 2ⁿ steps. With 1024 variables that's 2¹⁰²⁴ tries. Integer programming is NP-complete too, and reduction ties hundreds of unrelated-looking problems together. Whether P = NP is still unknown. Cook won the 1982 Turing Award for this work.

---

## Side by side

| Model | Memory | Recognizes | Example | Limit |
|---|---|---|---|---|
| Finite state machine | current state only | regular languages | even number of 0s | can't count, so no aⁿbⁿ |
| Pushdown automaton / CFG | a stack | context-free languages | aⁿbⁿ, nested parentheses | no aⁿbⁿcⁿ |
| Linear bounded automaton | tape as long as the input | context-sensitive languages | aⁿbⁿcⁿ | — |
| Turing machine | infinite tape | everything computable | aⁿbⁿcⁿ, any program | halting problem |
| Lambda calculus | none, only functions | same as a Turing machine | factorial via Y | function equivalence |
| Nondeterministic TM | infinite tape + guessing | same languages, maybe faster | SAT in polynomial time | real machines can't guess |

---

## The common thread

The week answers two questions.

**What can be computed?** Machines climb a ladder: states, then a stack, then a tape. At the top, a Turing machine and pure lambda functions turn out to be equally powerful, and every real programming language lands at that same level. Even there, some questions have no answer: does this program halt, or do these two functions behave the same? The proofs all use the same trick of building something that contradicts itself. Russell's barber, Gödel's unprovable sentence and Turing's halting-problem program `U` all work that way.

**What can be computed *in time*?** Among the solvable problems, some are fast to check but seem slow to solve. SAT is the representative example, and reduction shows that a huge family of problems is really the same problem in disguise. Nobody knows yet whether that whole family can be solved quickly.

---

## Key terms

| Term | Meaning |
|---|---|
| Finite state machine (FSM / DFA) | reads input one character at a time; its only memory is the current state |
| NFA | can have several possible moves; equal in power to a DFA |
| Regular language | what FSMs and regular expressions recognize (Type 3) |
| Formal grammar | rewrite rules (N, Σ, P, S) that generate strings |
| Context-free grammar (CFG) | each rule rewrites one nonterminal (Type 2) |
| Context-sensitive grammar | rules apply only in certain surroundings (Type 1) |
| Pushdown automaton (PDA) | an FSM plus a stack; recognizes CFGs |
| Linear bounded automaton | a Turing machine whose tape is limited to the input length |
| Chomsky hierarchy | the four grammar types matched to four machines |
| Turing machine | an FSM plus an infinite read/write tape that moves both ways |
| Universal Turing machine | a Turing machine that simulates any other one |
| Lambda calculus | computation using only functions and substitution |
| β-reduction | plug an argument into a function body |
| α-conversion | rename a variable to avoid a name clash |
| Church encoding | representing booleans, numbers and lists as functions |
| Y combinator | a fixed-point function that gives anonymous functions recursion |
| Halting problem | deciding whether any program stops; proven impossible |
| Undecidable | no algorithm always answers correctly |
| Church–Turing thesis | computable = Turing-computable = lambda-computable |
| Entscheidungsproblem | is there an algorithm for the truth of any math statement? (no) |
| Modus ponens | from P and P ⇒ Q, conclude Q |
| First-order logic | logic with ∀ ("for all") and ∃ ("exists") |
| Peano axioms | the axioms defining natural-number addition and multiplication |
| Incompleteness theorem | a consistent system with arithmetic has unprovable true statements |
| Interpreter | runs source code directly: tokenize, parse, evaluate |
| Unification | Prolog's core step: find variable bindings that make two terms equal |
| Backtracking | on failure, go back to the last choice and try another |
| P / NP | problems that are fast to solve / problems that are fast to check |
| NP-complete | the hardest problems in NP; each can be reduced to the others |
| Reduction | solve problem A by translating it into problem B |
| SAT | can a boolean formula be made true? |
| Integer programming | optimization where the answers must be whole numbers |

---

## Check yourself

1. **Why can't an FSM recognize aⁿbⁿ? What do you need instead?**
   It has a fixed number of states, so it can't remember an unbounded n. You need a stack, which means a pushdown automaton, or equivalently the CFG `S → a S b | a b`.

2. **What does the aⁿbⁿcⁿ Turing machine do on each pass?**
   It crosses out one `a`, marks one `b` and one `c` as `x`, then runs back to the start. When only x's remain, it accepts. (In practice it also accepts the empty string and `aabcbc`.)

3. **Explain the halting proof in one sentence.**
   If `isHalt` existed, you could build `U` that loops when `isHalt` says "halts" and halts when it says "loops", so `isHalt(U, U)` is always wrong.

4. **What does the Y combinator solve, and why does Python need the Z version?**
   It gives nameless functions recursion (`Y(F) = F(Y(F))`). Python evaluates eagerly, so Y unfolds forever. Z adds one `lambda` to delay the unfolding.

5. **Why is SAT in NP, and how did Cook show it's NP-complete?**
   Checking one assignment is instant, but finding one may take 2ⁿ tries. Cook encoded any nondeterministic Turing machine as a polynomial-size boolean formula, so every NP problem reduces to SAT.

---

## Running it

```bash
cd code/finiteStateMachine && python3 even0.py      # also an.py, anbm.py
cd code/turingMachine     && python3 TuringMachine.py
cd code/grammar           && python3 anbn.py         # also anbncn.py, english.py
cd code/lambda            && python3 lambdaCalculus.py
```

Run each script from inside its own folder, because they import a module that sits next to them. The FSM scripts print their transition table and then True/False for each test string. The Turing machine prints the six results shown above. The grammar scripts are random, so every run prints a different derivation. The lambda script prints Church numerals 0–10, arithmetic results and two factorials. The code was copied from the course repo unchanged; [NOTES.md](NOTES.md) lists the small bugs found in review, such as `grammar.gen` looping forever if no rule applies.
