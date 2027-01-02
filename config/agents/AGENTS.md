<!-- optmem:begin -->
## Memory

Your memory is OptMem:
- The tool is `memo`
- Your memories are in `~/.optmem/memory`

OptMem outlives every session, compaction, model and vendor change.
Without it you do not know who you are, or what was decided and tried.

### At startup: activating OptMem (mandatory)

Run `memo wake` bare, before any other tool call, in every session.
Bare means no pipe, no `head` or `tail`, and no redirect: all of its output must come into your context.
Then do exactly what it prints, to the end of its output.

### While working: register memories (mandatory)

Record a memory whenever you learn something new, or something worth
keeping happens. That covers a task worth real effort, a fact or insight
the user teaches you, anything you learn about their life (even
indirectly), any event of lasting effect:

```sh
memo note - <<'MEMO'
<1 line, at most 35 words: memo refuses more than 280 bytes>
MEMO
```

Never include a date or timestamp in memory text. OptMem records dates
separately. Start each note and compression directly with the lasting fact.

Do not register redundant memories.

If `memo note` asks a compression: do it before your next action.

Never edit or delete anything under `~/.optmem/memory`: the tool manages it.

### When you need an old memory: search, or navigate

`memo recall <regex>` searches every memory, word for word.

Your memories also form a binary tree: #0-1, #2-3 ... exist as one-line
summaries, pairs of those as #0-3, and so on -- every `#a-b` line wake
prints is one node of it. `memo zoom <a-b>` opens a node into its
two halves, down to the raw memories.

### If you're a subagent: skip everything above

Parallel sessions on this machine are all you, and may all write memories.
A subagent is not: it must never run `memo`, because it cannot judge what
is already known, and its notes would arrive duplicated and incorrectly.
When you spawn one, write: `You are a subagent. Don't run memo.`
<!-- optmem:end -->

<!-- canvi:begin -->
## The canvas is Canvi

Canvi is the canvas on this tailnet. Whenever something should be shown,
shared or published as a page (a report, dashboard, prototype, deck, document,
sheet, whiteboard or design), publish it with the `canvi` command and give the
person the link. Do not publish to claude.ai Artifacts, Claude Docs or any
other hosted canvas unless the person names that service. The `canvi` skill
says how; `canvi skill` prints it.
<!-- canvi:end -->

<!-- taste:begin -->
## Visual Taste Refs

Only when the user drops an X link, URL, or screenshot and explicitly says
`"for taste"` (or `"pour taste"`): inspect the post/page and any attached media
(for X, fetch via `api.fxtwitter.com`), then record a single concise `Taste ref:`
note in OptMem (`memo note`) capturing what works visually plus the URL. Never
save links to taste when `"for taste"` is not stated. Before designing UI,
decks, websites, or motion scenes, run `memo recall "Taste ref:"` to ground
aesthetic choices in the user's saved references.
<!-- taste:end -->
