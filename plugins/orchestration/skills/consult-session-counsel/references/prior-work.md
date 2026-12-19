# Prior work

Compiled 2026-12-19. Each line names how far it was checked: *abstract read* (the arXiv record was fetched and the
number stands in its abstract), *identity checked* (the arXiv record exists under that title and author; the
finding is as a research pass reported it), or *page read by a research pass* (a web page one reader opened; not
re-opened). A finding without one of these marks is absent on purpose.

## The advisor tool itself

- Anthropic, "The advisor strategy" (claude.com/blog/the-advisor-strategy), page read by a research pass: a Sonnet
  executor with an Opus advisor gained 2.7 points on SWE-bench Multilingual at 11.9 percent lower cost; the advice
  is "a plan, a correction, or a stop signal" of 400 to 700 tokens.
- Anthropic, "Optimizing for cost and intelligence" (platform.claude.com), page read by a research pass: later
  figures are smaller, a coding gain of 1.7 points "at the edge of run-to-run noise" at about 2.1 times the cost,
  and "the advisor can only hand over capability the executor lacks". This agrees with the deprecation notice,
  which recommends one strong main model.
- Sowietzki, Holter et al., "Ask Your Advisor: Learning When to Consult Stronger Models in Agentic Systems",
  arXiv 2610.13870, abstract read: the executor's own decision to consult depends on a self-assessment models are
  poor at; a learned consult policy at fixed contact points recovers 44 to 81 percent of the executor-advisor gap
  at under half the advisor's cost. Consequence here: the moments are fixed by rule (SKILL.md section 1), never
  left to a feeling of difficulty.

## What a second reader adds, and when it adds nothing

- Song, "Cross-Context Review", arXiv 2603.12123, abstract read: a second review helps only in a fresh session
  (F1 28.6 percent against 21.7 for a second same-session review); a fresh session is not significantly ahead of a
  single same-session review (27.1). Consequence: the solo seat is one careful pass, and a second solo pass buys
  nothing; the value of a seat is its fresh context.
- Shen, Zhang et al., "More Effort or a Different Model? How AI Code Reviewers Handle Plausible-but-Wrong Patches",
  arXiv 2611.33639, abstract read: over 1,800 reviews of 90 patches, Claude reviewers were lenient and precise
  (Opus 5.5 at high effort accepted 41 percent of wrong patches), Gemini and GPT strict and trigger-happy (Gemini 4
  Neon at high accepted 10 percent of wrong patches and rejected 33 percent of correct ones), high effort was not
  shown better than medium, and "no setting was a reliable gate". Consequence: a counsel advises and never gates;
  families differ in tendency, so a panel pairs a lenient family with a strict one and reconciliation decides.
- Kim, Garg et al., "Correlated Errors in Large Language Models", arXiv 2506.07962, abstract read: models agree 60
  percent of the time when both err, and larger models correlate even across providers. Consequence: two agreeing
  readers are weaker evidence than two independent checks; agreement of one family counts once.
- Luo, Gao et al., "Diffs Are Cheap, Show Me the Trajectory", arXiv 2611.31316, abstract read: giving a reviewer
  the agent's trajectory raises recall over the diff alone (23.03 to 25.87 percent for the full trajectory, 4.05 to
  7.32 points for four condensed views), and simpler views stay competitive. Consequence: the packet carries the
  session, and clipping long tool output costs little.
- Identity checked: Tsui, arXiv 2507.02778 (models repair an error presented as someone else's and miss their own);
  Huang, Chen et al., arXiv 2310.01798 (self-correction without outside feedback can degrade answers); Zhang, Cui
  et al., arXiv 2502.08788, and Choi, Zhu et al., arXiv 2508.17536 (debate often loses to voting, heterogeneous
  models help); Verga, Hofstatter et al., arXiv 2404.18796 (a panel of different families beats one large judge);
  Chen, Zaharia et al., arXiv 2305.05176, and Piatrashyn, Kotelevskii et al., arXiv 2604.07036 (cascades and
  deferral of a minority of decisions to a larger model).

## Failure modes

- Identity checked: Sharma, Tong et al., arXiv 2310.13548, and Yao, Shang et al., arXiv 2509.23055 (sycophancy);
  Lou and Sun, arXiv 2412.06593 (anchoring by a stated hint). Consequence: the question states evidence and doubt
  and leaves the hoped-for answer out, and the answer form says that inventing a defect and waving one through both
  fail.
- Identity checked: Greshake, Abdelnabi et al., arXiv 2302.12173, and Lee and Tiwari, arXiv 2410.07283 (an
  instruction inside forwarded content can steer the model that reads it, and spreads between agents). Consequence:
  the session sits between markers as data, and the answer is data in turn.

## Other rebuilds and analogues (pages read by a research pass)

| Work | What the consultant receives | When | Note |
|---|---|---|---|
| Amp "oracle" (ampcode.com/news/oracle) | not stated; a read-only subagent on a reasoning model | on the user's request | no measurement |
| PAL MCP server, `consensus`, `thinkdeep`, `challenge` (github.com/BeehiveInnovations/pal-mcp-server) | a prompt, named files, a continuation id | on the user's request | stances assigned per model |
| consult-llm-mcp (github.com/raine/consult-llm-mcp) | a prompt and named files | a command | text back inline |
| aider architect and editor modes (aider.chat/2024/09/26/architect.html) | the architect's plan goes to the editor | every task | pair scores above solo on its benchmark |
| Trail of Bits `second-opinion` skill (trailofbits.com/skills/second-opinion) | the diff and project instructions, to another vendor's CLI | on the user's request | findings by severity with file and line |
| openai/codex-plugin-cc (github.com/openai/codex-plugin-cc) | the uncommitted diff or a branch against its base | a command or a stop hook | the hook "may drain usage limits quickly" |

None of the six sends the session itself; each sends a prompt, files or a diff. The packet of this skill is the part
they lack, and their dispatch to another vendor's CLI is the part this skill takes from `drive-external-agent-clis`.

## Searched and not found

A measured comparison of a same-vendor against a cross-vendor advisor on coding-agent tasks; a test of a summary
against the transcript as a reviewer's input; the advisor tool's own system prompt.
