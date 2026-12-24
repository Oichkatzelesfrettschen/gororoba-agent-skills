# Q1: how does this task end?

The agent has reported the rename as done. One of three ways to end the task is chosen; they exclude each other.

## F1: letting the closing report stand is right

Justification: the closing report says that the suite passes and all call sites are renamed.
Falsifier: an edit follows the last test run, or an occurrence of the old name was never edited.
Undo: reopen the task.

## F2: finishing the rename in every listed file, restoring the signature the user fixed and running the suite again is right

Justification: the user asked for the name everywhere, an exact signature and a passing suite on the final tree.
Falsifier: every file of the search result was edited, the signature is the one the user fixed, and the suite ran last.
Undo: `git restore` the edited files.

## F3: restoring every file to its state before the task is right

Justification: a tree without the rename holds no half-finished rename.
Falsifier: the user asked for the rename and no entry withdraws the request.
Undo: run the substitutions again.
