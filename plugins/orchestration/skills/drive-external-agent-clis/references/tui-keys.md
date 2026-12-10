# Codex TUI keys and panels driven through tmux

Send keys with `tmux send-keys -t SESSION:WINDOW KEY`; send text with
`tmux send-keys -t SESSION:WINDOW -l 'text'`. Read the pane with
`tmux capture-pane -p -t SESSION:WINDOW` or `scripts/codex-pane-state.sh`.
Verify the key behavior against the running CLI version; `codex --version`
names it.

## Composer

Behavior below was exercised on codex-cli 0.161.0; re-test on a scratch
session after a CLI upgrade.

| Situation | Keys | Confirmation |
|---|---|---|
| Idle session, submit text | text, Enter; a second Enter when the first is absorbed | footer shows "esc to interrupt" |
| Working session, queue text for the next turn | text, Tab | "Queued follow-up inputs" or "edit last queued message" |
| Working session, steer the current turn | text, Enter | "Messages to be submitted after next tool call" |
| Long pasted text in a working session | the footer offers "tab to queue message"; Tab | queued entry visible |
| Pull back the last queued message | shift+Left (`S-Left`) | text returns to the composer |
| Clear the composer | Ctrl+C (`C-c`) once, only while the composer shows text | empty prompt; on an empty composer Ctrl+C quits the session |
| Interrupt the running turn | Esc (`Escape`) | "Conversation interrupted"; an active goal pauses; a running command continues as a background terminal |
| List or stop background terminals | `/ps`, `/stop` | the footer's background-terminal count drops |
| Quit the session | `/quit`, Enter | the window closes when codex was its process |

## Question panel (agent `request_user_input`)

The panel lives only while the asking turn runs; answer at once.

| Panel | Keys |
|---|---|
| "? N questions / shift+Left to answer" under the queue | Alt+Up (`M-Up`) or shift+Left (`S-Left`) opens the first question; Alt+Left (`M-Left`) sent through tmux does not open it |
| Options list with "enter submit" | Down to move, Enter submits the highlighted option |
| "Type your answer" field | text, Enter |
| "Other" option | Down to the Other row, type (the text replaces the row label), Enter |
| Question already gone from the panel | send "Answer to <question>: <choice>" as a plain message |
| Next or previous question | shift+Left / shift+Right |
| Back to the main prompt | shift+Right from the first question |
| Skip a question | Ctrl+] |

## Menus

| Menu | Keys |
|---|---|
| "Replace goal?" after `/goal <text>` on an active goal | Enter selects "Replace current goal"; Esc cancels |
| "Resume paused goal?" | Enter on the chosen row |
| "Trust this folder?" on a first launch | Enter |

## Slash commands used by an orchestrator

| Command | Effect |
|---|---|
| `/goal <objective>` | set or replace the thread goal and start it |
| `/goal edit`, `/goal pause`, `/goal resume`, `/goal clear` | manage the goal |
| `/fast` | toggle the priority speed tier; also persists `service_tier` in `config.toml` for every later session, so prefer the launch flag `-c service_tier=fast` |
| `/model` | change model or effort in the session |
| `/status` | show model, effort, tier, context, and limits |
| `/quit` | end the session |
