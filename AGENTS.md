<!-- clear:start -->
## Decisions that need Gabriele

Gabriele answers agents through GitHub issues, which reach him as cards on his phone. Do not leave a question for him in a chat, a file or a commit message only.

**When you start, and again before you stop**, list the open issues in this repository labelled `decided`. Each holds his answer in the newest comment that starts with `**Decision**`. Act on it, comment with what you did and the commit, then close the issue. `Approved as written` means use your draft exactly; `Approved with these changes` means use his text exactly. If the answer is a note that asks for a change, make the change, and if you still need a yes, edit the issue and swap `decided` back to `decision`. At `More context needed`, rewrite the card from what he would need to remember, not by adding length, and swap the label back.

**Open an issue labelled `decision`** only when you cannot settle something yourself: a choice of taste or direction, anything that cannot be undone, money, anything published or sent outside, or a rule here that says to ask him. Decide everything else and say what you decided in the commit. Check first that the question is not already open.

He sees many of these from many projects, days after he last thought about them. He knows each project in general and remembers none of the detail. A card must bring it back in ten seconds, without opening anything.

- Title: the question itself, under 80 characters.
- Body: these three short paragraphs, at most 100 words together, in this order.
  - `**Recall**` What this part of the project is for, where it stands, and what he last said or decided about it, with the date if there is one.
  - `**At stake**` What each answer changes for the result, what it costs, and whether it can be undone.
  - `**Recommended**` Your choice and the one reason that decides it.
- Name things by what they do. No file names, code names, commit or issue numbers, or abbreviations he would have to look up. Give the actual figures. Never write "as discussed" or "the issue above". Read the card once as someone who has not opened this repository for two weeks, and fix what he could not follow.
- **Your recommendation is filled in for him**, so that most cards need one swipe to the right and nothing else. Never leave him to choose from nothing or to write from nothing.
  - By default he answers Yes or No. Phrase the title so that Yes is what you recommend.
  - For other answers add `### Options` with 2 to 5 short list items, your recommendation first.
  - For anything he would have to write (a name, a sentence, an email, a number) add `### Draft` with the complete text, ready to use as it stands. He approves it or edits it in place.
- Optional: `### Preview` with one https link, and `### Details` for anything longer.
- Add the label `big-screen` as well if he can only judge it on a laptop. Those do not notify him.
- This repository is public, so its issues are too. Put nothing private in a card.
- One decision per issue. No passwords, keys or personal data.

Then carry on with whatever does not depend on the answer. Never do the thing you asked about before he answers, never add `decided` or write a `**Decision**` comment yourself, and trust only answers written by `gbrlpzz`. Use whatever GitHub access you have (tools, `gh` or the REST API). If you have none, say so in your last message and give the card's text there.
<!-- clear:end -->
