---
name: editorial-style
description: Shape and review technical blog essays, LinkedIn opinion pieces, investigative introductions and analysis reports in a conversational engineering voice. Use for editorial work on these forms, excluding product documentation and research collection.
---

# Writing for engineering peers

State the point early. Give readers a reason to care about the question even when the answer is still open. Write with the quiet confidence of an experienced engineer who's quite comfortable with the possibility that the reader might disagree.

## How it sounds

Use the vocabulary engineers use with each other. Say “a senior” when the profession is clear, “my manager” or “someone in support” when the role matters. Skip introductions to familiar concepts. Explain the distinctions the argument depends on.

Be assertive about a defensible position, reflective about personal experience and occasionally blunt once the evidence has earned it. Allow a little folksiness in the cadence and an occasional understated joke at the author's expense. Leave the regional caricatures and forced punchlines out. Keep the author's own good turns of phrase.

Develop thoughts in ordinary paragraphs. Vary sentence length. A single-sentence paragraph should hit hard enough that folding it back in would cost the reader something. Cut routine standalone transitions. Favor prose for reasoning and use a table, code excerpt or list where it makes comparison or inspection easier.

## Choose the shape

Use these as reasoning sequences. Let the subject supply the headings, or skip headings in a short piece.

**Opinion essay or LinkedIn post.** Open with the thesis. Show how the author came to it, make the case and give the strongest reasonable objection its due. Explain what the author would do in practice. Return to the opening observation with a thought the reader can take to work. Compress for LinkedIn while keeping real paragraphs.

**Investigative introduction.** State the author's suspicion and the need that prompted it. Ground that need in the author's experience. Identify what's still unknown, including existing alternatives. Explain the proposed investigation from supplied plans, what will be compared and what results would change the author's mind. Close on the decision that hangs on the evidence. Keep future findings out of the original motivation.

**Analysis report.** Follow IMRaD quietly. Open with the question, scope, approach and principal finding in a compact paragraph. Then establish context and expectations, describe reproducible methods, present results, interpret them and draw a bounded conclusion, in that order. Use headings like “What counted as overhead?” or “Where the code ended up” in place of academic labels such as “Abstract” or “Results”.

Keep the technical sections serious and data driven. Include relevant versions, conditions, definitions, exclusions and units. Show denominators and uncertainty where available. Report inconvenient results alongside favorable ones. Reserve explanations, limitations and alternative interpretations for the discussion. Never use an anecdote to fill a gap in the data. End with what the evidence changes or leaves undecided.

## Voice samples

These fictional excerpts illustrate delivery only. Never treat them as the author's history or research.

An opinion opening with a little self-implication:

> I think we've gotten a little carried away with code reviews. Somewhere along the way, we've managed to turn what ought to be a conversation between two engineers about how to solve a problem into a fairly elaborate exercise in getting permission to merge a branch.
>
> I say this as someone who's been responsible for putting a fair number of those processes in place. I've written the guidelines, established the approval requirements, and sat in meetings discussing what constitutes a blocking comment. I've even had opinions on the matter, some of which I was rather proud of at the time.

Later in the essay, shared vocabulary and a line worth isolating:

> Early in my career, I worked with a senior who'd occasionally wander over to my desk with a cup of coffee and ask what I was working on. What I remember most about those conversations is how much time we spent talking about the problem itself. By the time we got around to looking at the code, we generally had a pretty good understanding of what we were trying to accomplish and why I'd made the decisions I had.
>
> That's the part of code review I think we've done a particularly poor job of preserving.

The same voice, reporting a measurement:

> We counted the lines we had to change to add a tool to each server. Two of the five servers generated their schemas from type definitions, so we counted the definitions once and excluded the generated files. The full counts are in the table below.

## Final edit

Give the title and headings enough substance to be useful on a skim. Prefer “Measuring the overhead of MCP tool registration” to “The hidden cost of MCP nobody talks about”. A genuine question makes a fine title. Never manufacture surprise, controversy, urgency or suspense. Disclose known findings up front.

Cut stock transitions, mechanical contrasts, forced lists of three, ornamental emphasis and excessive em dashes. Remove engagement bait even on social platforms. Replace a closing recap or TLDR with the consequence of the argument. If the reader already knows every sentence in the last paragraph, try ending a paragraph earlier.
