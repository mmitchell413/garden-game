# Talking with the neighbors

Design proposal for Cottage Hollow and the other five gardens

## What is built

[TalkCard](../src/ui/talk_card.gd) is the dialog box along the bottom of the screen: the neighbor's
face, at most three lines, and **Go on** while there is more. Then the answers come up above it.
[StallCard](../src/ui/stall_card.gd) only trades.

- `pages_of` splits any text into pages of three lines, after a full sentence if it can. An empty
  line in the text (`\n\n` in JSON) starts a new page.
- `_topics` lists what can be talked about, the most pressing first. Four fit at once, and the rest
  wait behind **And another thing**. Stall and goodbye are always last.
- A neighbor brings up a favor once, and again when you have it with you. Season projects, a found
  keepsake and today's invitations open the conversation once a day.
- Their lines are in [data/talk](../data/talk), about 95 each. `replies` gives up to two things to say
  back, each with its answer. The conditions are explained in
  [neighbor_talk.gd](../src/garden/neighbor_talk.gd). How they ask, thank and wait is in
  [neighbors.json](../data/neighbors.json).
- Playtest steps: `visit pip`, `favor pip radish 3 5`, `line 74`, `text_size 1.25`.

The rest of this page is the original proposal.

**Start with Wren.** A player who came for the forecast should be able to leave with a secret alphabet, try it on the two pinwheels by the bell, and come back to find out what a child made of their message. A player who just wants the forecast should see it in one choice.

## What opens when I talk?

Press **Talk** beside a stall (E or controller X by default). Keep the world in view and bring up a dedicated cream paper panel across the lower part of the screen. Show a close portrait, name and occupation, one or two sentences, then the player's replies. Keep the shop list off this panel. The neighbor faces the player and gives their familiar greeting sound once.

| Part of the panel | Example on a return visit to Wren |
| --- | --- |
| Speaker | **Wren** · Weather-watcher |
| Line | “My youngest pupil waves at our pinwheels every morning. Today she asked why they never wave back.” |
| Featured reply | **Let's teach them.** |
| Other topics | **More to talk about** |
| Always in the same place | **Forecast & almanac** · **See you soon** |

- The first reply follows the line. A question can reveal something personal, lead to an activity or simply get a funny answer. Keep the first exchange short enough to read at a glance. Never make players click through a greeting to trade.
- **More to talk about** holds other live conversations, a specific question for this neighbor, their crop request and **Remember together**. List unfinished business first, group old memories under one entry and hide empty groups. A player can ask for a clue again. The reply **Maybe later** leaves the opportunity open.
- The service button opens **Sell produce**, **Browse seeds**, **Tools & upgrades** or **Forecast & almanac**. Bramble keeps Picnic recipes there. Wren shows today's outlook even if the almanac is already owned. A guest without spending rights can read it, browse and take part in free stories. Explain the restriction beside the relevant action.
- Show each handoff in its own conversation beat. Name the exact amount, shared cost and return before the final button, e.g. **Give Pip 3 radishes**. Keep protected-produce warnings in the shop. After a deal, leave shoppers on their shelf. After a favor, give the neighbor room to say thanks and teach any newly earned recipes.
- Accept selects, Back returns one level and Back at the greeting leaves. Keep **Back to the garden** in the shop for a direct exit. Preserve focus on return, use remapped prompts and suppress the interact press that opened the panel. No auto-advance or mandatory typewriter delay. Keep the existing solo clock pause and live co-op clock.

### Which line goes first?

Pick **one** featured topic when opening the conversation. Keep the rest available. For example, Pip can take a windblown ribbon today, discuss a seasonal planting and accept her thimble on the same visit.

1. An actionable event that goes away tonight, such as Pip's ribbon. Then the opening week's current invitation, such as Bramble's free cress pot.
2. Something the group has brought back or a seasonal decision that is ready. When tied, lead with the one the player is following, then use a stable order.
3. A fresh reaction to an activity the group finished, then an unfinished personal story, then an invitation unlocked by an earlier story. A player who has already heard the clue can find it under **More to talk about**. Let the neighbor talk about something else.
4. A line about a real garden detail, a season or the neighbor's own life. Rotate eligible lines and avoid an immediate repeat when possible.

After a handoff, show the response and let the player pick what to do next. Never replace a line mid-read with a trade notice or a new morning. Recheck any action before accepting it. If a friend got there first, acknowledge the result and offer the next step.

### Give players a reason to chat on quiet days

Start each neighbor with three short exchanges that draw on a saved event, plus one that works in an empty garden. Let the player joke, ask a question or leave. No answer earns extra friendship. Save a preference only when the neighbor can use it again.

| What happened | The neighbor notices | A reply opens a little more |
| --- | --- | --- |
| You shared the cress | **Bramble** · “I cut your sandwich in triangles. Corners are where the butter hides.” | **I like the crusts.** At tea he says, “End of the loaf, just as you like it.” |
| You returned the ribbon | **Pip** · “I've tied it on with three knots this time.” | **What was the third for?** “A very persuasive sparrow.” |
| Clover's perch is by the pond | **Burdock** · “Good spot. She's taken up fishing.” | **Caught anything?** “My hat. Twice.” |
| No history yet | **Wren** · “Do you think it rains above the clouds?” | **Who could we ask?** “A swallow. I've yet to get one to sit through the question.” |

Keep a player's tastes local. A guest who joins a long-running garden should hear “Someone saved me a sprig” when the game only knows that the group helped.

## How the relationship grows

The garden already has four keepsake stories, eleven seasonal projects and paid crop requests. Give players a personal reason to revisit the **place they helped restore**. A neighbor can invite them back before the first regular harvest. No daily talk bonus, decay or required streak.

| When | What opens up |
| --- | --- |
| First meeting | A personal question and the existing keepsake story. Each neighbor can be approached first. Trade is always available. |
| Restore that neighbor's part of the Grand Botanical Garden | Their next visit offers a short activity there. No overnight wait or requirement to finish the other three stories. |
| Finish the activity | The object stays playable. The neighbor remembers the first outcome and reacts to later changes. A guest can hear the story behind it. |
| Become old friends | Unlock a short scene about someone else in town. For example, Wren has a drawing of a steamy window. Ask Bramble what was baking that day. Each side has a line even if visited out of order. |
| Finish all four activities | Later expansion idea for **Open garden**. Invite a host at their stall and ring the bell to begin. The host leads a gathering around their installation. Change hosts freely on another visit. The bell still works for duets. |

**Use one friendship rule.** Today, greetings count projects toward friendship, Places counts paid favors alone and a lack of earnings can keep a greeting stuck on the introduction. Use the same status for conversation and **Places → Neighbors**. Count each paid favor, completed seasonal project, restored keepsake and completed personal activity once for its neighbor. Zero means New neighbors, one or two means Getting to know you, three or more means Old friends. A repeat performance never adds another point. Keep introductions local to each player and separate from the garden's shared relationship.

**Keep lessons predictable.** Craft lessons, request rotation, seed gifts and the favor ribbon still use actual paid favors. Show the difference in words, e.g. “Old friends · 2 of 3 crop favors for the wishing well and umbrella crock.” A returning save gets credit for its past work immediately. Nobody loses a recipe.

**Give Places a useful next line.** Show the action, landmark and any timing in plain language. “Try the two pinwheels beside the Grand Botanical Garden bell. Moon, Sun, Sun.” Let the player follow one clue locally and dismiss it. Keep today's outing and the existing seasonal project independent. A missed day never erases an accepted personal activity.

For example, a player can restore Wren's wheels, send a message and help her fly a kite in spring. They are now old friends even with an empty basket. Another player could get there through three crop favors and learn both recipes. Either path opens the scene with Bramble. The pinwheel activity always needs the wheels in place.

## First playable chapter · A wave back

Wren's original story ends with two pinwheels in the Grand Botanical Garden. On the next visit, open with the exchange above. Allow an unhurried detour through **More to talk about**.

> **You** · What else has she asked you?
>
> **Wren** · Whether a cloud knows when it's raining. I had to sit down for that one.

**Let's teach them** opens a second beat.

> **Wren** · She drew a sun on one wheel and a moon on the other. Three turns make a message. What shall we send?
>
> **You** · Good morning. / Sweet dreams. / Maybe later.

| Choice | Wren's clue | What she says when you return after flying it |
| --- | --- | --- |
| Good morning | “One moon, then two suns. The second sun is for sleepyheads.” | “She waved twice. Once for herself and once for her dad, who slept through the first sun.” |
| Sweet dreams | “One sun, then two moons. She insists the owls deserve one of their own.” | “She drew one moon tucked up in bed. The other one's reading to it.” |

1. **Try a message.** The choice gives the player a suggested pattern. Walk down the short market branch to the bell. Face either wheel and interact to stamp its symbol onto a small blank pennant. Three turns, in any order, at any speed. Retain the usual spin and add a distinct response to a stamp. Show words and shapes in reduced motion.
2. **Experiment.** Each of the eight patterns means something. Reveal the translation before committing and offer **Undo last turn**. An unexpected result might be funnier than the intended one. A player who picks “Sweet dreams” can discover and fly “Bring biscuits” instead. No time, weather, supplies or second player required.
3. **Fly the flag.** Label the action as shared. The chosen pennant unfurls by the wheels and a smaller matching flag appears at Wren's stall. This completes the activity right there. No trip back to collect a prize. The first player's finished flag becomes a shared memory. Any player can change the live signal later.
4. **Come back for the answer.** On the next visit Wren answers the message actually sent. If the group changes it, remember the original in **Remember together**. A later visit to Bramble after “Bring biscuits” gets “That flag was facing my kitchen. I took the hint.” Give players reasons to try other combinations without an eight-box checklist.

| Sun wheel first | Meaning | Moon wheel first | Meaning |
| --- | --- | --- | --- |
| Sun · Sun · Sun | Bring a hat | Moon · Sun · Sun | Good morning |
| Sun · Sun · Moon | Bring biscuits | Moon · Sun · Moon | Fireflies tonight |
| Sun · Moon · Sun | Time for a nap | Moon · Moon · Sun | One more story |
| Sun · Moon · Moon | Sweet dreams | Moon · Moon · Moon | Five more minutes |

## Give each neighbor a different kind of play

Use a distinct skill and a different kind of reward at each restored landmark. Aim for two to five minutes on a first visit. Let players stop after the conversation or return just to play.

| Neighbor and opening | What the player does | Lasting change and reason to return |
| --- | --- | --- |
| **Pip · The blank packet** — “Gran drew everything on this packet except the flower.” | Inspect three sample blooms beside the restored borders. Compare a leaf sketch and petal clue, then brush the matching bloom. A near miss reveals another detail. Choose where to sow its stripe of color. | A matching patch appears in the border. Pip sketches the chosen flower on her packet. She can offer another identification puzzle using familiar blooms. |
| **Burdock · Two hats wide** — “We both fit. Then my brother brought his cart.” | Try rolling a toy cart through the rose arch. Rotate a long load or split it into two trips. The projection shows what will catch. A friend can take the other end, and the cart stands on its own for solo play. | Burdock marks the successful packing plan on the post. Try a different shaped load later. He tells a different version depending on the number of trips. |
| **Bramble · The last seat** — “Mum could tell who was coming by which cup was missing.” | Listen to two guests' preferences. Set the bench for tea using a tray of borrowed cups and snacks. Seat a shy guest beside the flowers or a storyteller by the path. Both arrangements work and change the conversation. | Leave the chosen setting on the bench. The next tea pairs different neighbors and reveals a small story about one of them. No produce required. |

Keep Pip quick and curious, Burdock sparing with words, Bramble attentive to who might be left out and Wren delighted to be proved wrong. Write each invitation, clue, optional question, response and later recollection together. Never claim the group did something the save cannot establish.

## Build order and checks

1. **Separate conversation from commerce.** Route [HUD](../src/ui/hud.gd) through one conversation owner that switches between a new dialogue panel and [StallCard](../src/ui/stall_card.gd). Share the reading, cursor, pause and close lifecycle. Adapt [GnomePortrait](../src/ui/gnome_portrait.gd) with the [neighbor looks](../data/neighbors.json), closer framing and no drag. Keep existing trade validation and reserved-sale warnings in StallCard. Move the story, request, tea, opening week, outing and seasonal buttons into named topics. Check Bramble on days 1, 3 and 7 and Pip with three topics ready at once.
2. **Make progress legible.** Add a small topic selector that reads existing state and returns a line, reply IDs and eligibility. Reuse [keepsakes](../src/garden/neighbor_stories.gd) and [projects](../src/garden/season_projects.gd) for their current consequences. Put the friendship calculation in [Neighbor](../src/garden/neighbor.gd) and use it in [Places](../src/ui/places_page.gd). Keep [Market](../src/garden/market.gd) favor accounting unchanged. Test established saves with zero sales, several projects and previously earned lessons.
3. **Build only Wren's follow-up first.** Keep a shared invitation, first flag and current flag with the market so they travel across gardens. Keep the suggested pattern, draft and last line seen local to each player and save. Let any player continue an accepted invitation. On [Session](../src/net/session.gd), validate stage, location, three legal marks and the expected flag revision before publishing. Accept the first valid write once. Let a second player review the changed flag before replacing it. Default missing fields safely on older saves.
4. **Prove the interaction in the world.** The [two wheels](../src/world/botanical_garden.gd) sit close enough to compete with the bell. Choose the most directly aimed-at target and show its name before acting. Check all six garden layouts, both views, muted sound, reduced motion, remapped input and Largest text at 1280 × 720. Test undo, all eight translations, saving mid-task, reconnecting and two guests publishing together. Preserve solo completion, duet compost, trade permissions and [seasonal timing](first-week.md).
5. **Playtest before expanding.** Watch five players without prompting. Aim for four to find the forecast in one choice and complete a signal unaided, and three to go back for Wren's answer or experiment with a second message. Ask what they think earns a recipe. If they miss the wheels, fix the clue or targeting. If they never return, show the small answering flag more clearly. Then build the other three chapters, followed by the old-friend scenes and gathering.
