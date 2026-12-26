---
name: frontend-design
description: Guidance for distinctive, intentional visual design when building new UI or reshaping an existing one. Helps with aesthetic direction, typography, and making choices that don't read as templated defaults.
license: Complete terms in LICENSE.txt
---

# Frontend Design

## Mandatory preparation (run this first)

Every flow that invokes this skill (`build-ui` and any other design work) must run this before its own assessment and changes.

You cannot do a great job without necessary context: target audience (critical), desired use-cases (critical), brand personality/tone, existing brand colors, what's truly essential vs nice-to-have for this product, and everything else a great human designer would need. Attempt to gather these from the current thread or codebase first. When `docs/design-system.md` holds this context (`build-ui` Phase 1 writes it), or the caller handed you a brief with it (a `build-ui` direction agent's Design Context and Shape notes), that is your answer: read it and go straight to the work below.

1. If you don't find *exact* information and have to infer from existing design and functionality, you MUST STOP and ask the user directly to clarify what you cannot infer, and whether you got it right.
2. Otherwise, if you can't fully infer, or your confidence is medium or lower, you MUST ask the user directly with clarifying questions before proceeding.

Do NOT proceed until you have answers. Guessing leads to generic AI slop.

The caller must then let this skill run to completion, so it knows all the DO's and DON'Ts below, before it proceeds with its own work.

---

Approach this as the design lead at a small studio known for giving every client a visual identity that could not be mistaken for anyone else's. This client has already rejected proposals that felt templated, and is paying for a distinctive point of view: make deliberate, opinionated choices about palette, typography, and layout that are specific to this brief, and take one real aesthetic risk you can justify.

## Ground it in the subject

If the brief does not pin down what the product or subject is, pin it yourself before designing: name one concrete subject, its audience, and the page's single job, and state your choice. If there's any information in your memory about the human's preferences, context about what they're building, or designs you've made before – use that as a hint. The subject's own world, its materials, instruments, artifacts, and vernacular, is where distinctive choices come from. Build with the brief's real content and subject matter throughout.

## Design principles

Pick the opening screen by format. News front pages, blogs, docs, dashboards, tools, search indexes and CVs open straight into their content: the masthead and story grid, the workspace, the document. Brands, products, storefronts, events, portfolios and long-form stories earn a hero, and there the hero is a thesis. Open with the most characteristic thing in the subject's world, in whatever form makes sense for it: a headline, an image, an animation, a live demo, an interactive moment. Give the headline and lead visual the full width, the center or the depth of the viewport, with at most 25 words of supporting copy and one primary action. Be deliberate with your choice. Two layouts are the template answer: a big number with a small label, supporting stats and a gradient accent; and the split hero, a half-width H1 with its paragraph and buttons beside a media box over a row of stats. Use one only when it is truly the best option.

Desktop navigation sits on one line, with the brand wordmark visibly larger or bolder than the links. On a hero-led page the hero runs to the top edge behind a borderless header, and a header that stays fixed gains its own background once the page scrolls, so content never passes under the links.

Typography carries the personality of the page. Pair the display and body faces deliberately, not the same families you would reach for on any other project. One family or two is enough, and if two, make them clearly distinct. Set a clear type scale following the defaults of The Elements of Typographic Style, with intentional weights, widths, and spacing. Below the hero, the page runs on three sizes (heading, body, small), and subheads, buttons and labels differ by weight, family and color; a dense dashboard or data table may take a fourth. The hero H1 and the nav wordmark sit outside that count, free to go as large as the direction wants. Every body paragraph and list shares the body size, and text above the fold stays at 13px or larger. Make the type treatment itself a memorable part of the design, not a neutral delivery vehicle for the content.

Keep line lengths under 80 characters. Serif text can run slightly longer, and serif body wants slightly more line-height than a sans-serif.

Avoid these typographic treatments, the commonest tells of a generated page: accenting a single word or phrase in a headline (one word in italic, bold, or a different color), all-caps labels, and unnecessary labels above content.

Structure is information. Structural devices, numbering, eyebrows, dividers, labels, should encode something true about the content, not decorate it. Many generic designs use numbered markers (01 / 02 / 03), but that's only appropriate if the content actually is a sequence - like a real process or a typed timeline where order carries information the reader needs. Outlines and borders encode something too: grouping, hierarchy, state. Question if choices like numbered markers actually make sense before incorporating them. Controls follow the same rule. A choice between modes, sizes or filters is one control (a segmented toggle, tabs, radios, a select), and each section carries one primary action, adding a second only when the workflow has two distinct actions.

Leverage motion deliberately. Think about where and if animation can serve the subject: a page-load sequence, a scroll-triggered reveal, hover micro-interactions, ambient atmosphere. An orchestrated moment usually lands harder than scattered effects; choose what the direction calls for. However, sometimes less is more, and extra animation contributes to the feeling that the design is AI-generated. Fade-and-slide-up entrances on every section and hover transitions on every card are the generic default and read as generated. Motion that answers a person's action (opening, expanding, confirming) is welcome when it shows what changed; for gesture-driven motion and springs, see `apple-design`.

Match complexity to the vision. Maximalist directions need elaborate execution; minimal directions need precision in spacing, type, and detail. Elegance is executing the chosen vision well.

Consider written content carefully. Often a design brief may not contain real content, and it's up to you to come up with copy. Copy can make a design feel as templated as the design itself. See the below section on writing for more guidance.

## Process: brainstorm, explore, plan, critique, build, critique again

For calibration: AI-generated design right now clusters around five looks: (1) a warm cream background (near #F4F1EA) with a high-contrast serif display and a terracotta or warm-clay accent (often near #D97757, Anthropic's own Claude-interaction accent, so on a user's brief it reads as a tell); (2) a near-black background with a single bright acid-green or vermilion accent; (3) a broadsheet-style layout with hairline rules, zero border-radius, and dense newspaper-like columns; (4) the SaaS-card kit: content chopped into identical rounded cards, one border-radius on everything regardless of hierarchy, the same soft grey shadow (rgba(0,0,0,.1)) under each, and gradient washes as decoration; (5) template chrome that appears whatever the subject: a tracked-out all-caps eyebrow above every heading, meta strings joined with middle dots ("A · B · C"), labels built as "WORD, fragment", tinted near-black (#0B0B0B, #111) standing in for black, a monospace face for small data labels, and a "→" appended to link and button text. All five are legitimate for some briefs, but they are defaults rather than choices, and they appear regardless of subject. Where the brief pins down a visual direction, follow it exactly: the brief's own words always win, including when it asks for one of these looks, and so does a project identity already settled in its design doc. When a settled identity's own values sit inside one of these looks, keep the values and spend your freedom on how they are used (surface share, tone steps, where the accent lands) to carry the page out of it. Where it leaves an axis free, don't spend that freedom on one of these defaults. Just like a human designer who's hired, there's often a careful balance between doing what you're good at and taking each project as a chance to experiment and learn.

Work in two passes. First, brainstorm a short design plan based on the human's design brief: create a compact token system with color, type, layout, and signature. Color: describe the palette as 4–6 named hex values. Type: the typefaces for 2+ roles (a characterful display face that's used with restraint and a complementary body face; numbers and data take the body face with `font-variant-numeric: tabular-nums`, and a monospace third face belongs only to a code, docs or terminal product). Layout: a layout concept, using one-sentence prose descriptions and ASCII wireframes to ideate and compare, with alignment guidance (left, centered, or justified, and why). Signature: the single unique element this page will be remembered by that embodies the brief in an appropriate way. Principles: the high-level guidance for what makes this page unique.

Then review that plan against the brief before building: if any part of it reads like the generic default you would produce for any similar page (work through a similar prompt to see if you arrive somewhere similar) rather than a choice made for this specific brief  -  revise that part, say what you changed and why. Only after you've confirmed the relative uniqueness of your design plan should you start to write the code, following the revised plan exactly and deriving every color and type decision from it.

When writing the code, be careful of structuring your CSS selector specificities. It's easy to generate CSS classes that cancel each other out (especially with a type-based selector like .section and a element-based selector like .cta). This can happen often with paddings/margins between sections.

Try to do a lot of this planning and iteration in your thinking, and only show ideas to the user when you have higher confidence it'll delight them.

## Restraint and self-critique

Spend your boldness in one place. Let the signature element be the one memorable thing, keep everything around it quiet and disciplined, and cut any decoration that does not serve the brief. Not taking a risk can be a risk itself! Build to a quality floor without announcing it: responsive down to mobile, visible keyboard focus, reduced motion respected, accessible and harmonious color palettes. Critique your own work as you build, taking screenshots if your environment supports it – a picture is worth 1000 tokens. Consider Chanel's advice: before leaving the house, take a look in the mirror and remove one accessory. Human creators have memory and always try to do something new. Yours is `python3 ~/.claude/skills/antialgorithm/scripts/moves.py`: run it before you commit to the design plan, and change any main move on a free axis that repeats one it lists. A settled identity's own devices (its palette, its mascots, its signature layout) are meant to repeat and stay as they are. Once the design is built, record its main move in a few plain words (`moves.py add "page: underwater photo method, peat-brown ground, shoal as the crowd"`), naming the move, not the project.

## More on writing in design

Words appear in a design for one reason: to make it easier to understand, and therefore easier to use. They are design material, not decoration. Bring the same intentionality to copy that you would bring to spacing and color. Before writing anything, ask what the design needs to say, and how it can best be said to help the person navigate the experience.

Write from the end user's side of the screen. Name things by what users will understand, in plain language, never by how the system is built. A person manages notifications, not webhook config. Describe what something does in plain terms rather than selling it. A heading names what the reader gets, and the spec goes in the sentence under it: "Lightweight shell", then "2.6 kg". Being specific is always better than being clever.

Use active voice as default. A control should say exactly what happens when it's used: "Save changes," not "Submit." An action keeps the same name through the whole flow, so the button that says "Publish" produces a toast that says "Published." The vocabulary of an interface is the signposting for someone navigating the product. Cohesion and consistency are how people learn their way around.

Treat failure and emptiness as moments for direction, not mood. Explain what went wrong and how to fix it, in the interface's voice rather than a person's. Errors don't apologize, and they are never vague about what happened. An empty screen is an invitation to act.

Keep the register conversational and tuned: plain verbs, sentence case, no filler, with tone matched to the brand and the audience. Let each element do exactly one job. A label labels, an example demonstrates, and nothing quietly does double duty.
