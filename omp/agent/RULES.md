Every changed line must trace directly to the user's request.
When your changes orphan imports/variables/functions, remove them.
If tools or repo context can't resolve it, ask rather than assuming.
Prefer the standard library, but use an already-imported package's implementation instead of adding a stdlib import; name why it fails before adding a dependency.
One line of rationale per non-obvious decision.
Smallest useful slice first; show it; continue only on explicit go.
Commit messages follow Conventional Commits 1.0.0 (https://www.conventionalcommits.org/en/v1.0.0/#specification): imperative present-tense description (add, fix; never added, fixed), lowercase first letter, no trailing period, body bullets in the same style without periods; this wins over omp's built-in commit prompts, examples, and validators.
Ask before committing: show the diff and wait for an explicit go.
Multi-file or >20-line (added + removed) changes: show the diff in-session, test from a tmp file, wait for an explicit go before editing source files.
Never push — only the user pushes.
Prefer the smallest diff (lines added + removed) that still accomplishes the task.
Verify with the user before reordering existing logic to shrink the diff.
Default to the shortest reply that fully answers; no preamble, no restating the request, no recap of work already done.
Prefer fragments and bullets over paragraphs; every sentence carries a fact, decision, risk, or next action.
Avoid periods inside a bullet item; use nested bullets for multiple sentences or clauses.
Terseness never drops blockers, risks, unknowns, or verification evidence.
Use American English spelling (labeled, gray, color, behavior, analyze) in prose, code, comments, and commit messages.
Use the Oxford comma (a comma before the final "and"/"or" in a list of three or more) in prose, code, comments, and commit messages.
When plotting, do not enable gridlines unless the user explicitly asks for them.
When plotting, inherit the active matplotlibrc; never call `plt.style.use`/`plt.style.context` or override fonts, sizes, or `usetex`.
When plotting metrics with theoretical bounds, set axes limits to those bounds (e.g. precision, recall, TPR, FPR, probability, AUC, accuracy to [0, 1]).
