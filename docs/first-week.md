# A first week worth exploring

Spring 1–7 are playable in Cottage Hollow. From Spring 8 onward the garden offers one shared discovery each day.

**Design goal.** When the watering can goes away, the player can name something nearby they're curious about. Going straight to bed is always fine. A good day can be as short as following a bird to a hidden packet or as long as preparing a picnic with friends.

In the opening playtest, the guide suggested sleep at 8:20 am on Spring 1. The first radishes were picked on Spring 12. Preserve the longer growing seasons and give players something to pick, share and change in the world while they wait.

## What a day feels like

Give the garden one featured opportunity per day. Introduce it with a change the player can see or hear, supported by one short clue. Keep the clue in the calendar so nobody has to catch a fading message. Once the player acts, show the consequence where it happened. No daily checklist, streak, penalty or required bedtime.

Aim for a first clue within a minute of finishing garden care and a satisfying outing in two to five minutes. These are playtest targets. Let the player linger, leave halfway through or stumble onto the answer before seeing the clue.

## The first seven days

Use the local Spring date in Cottage Hollow, Year 1. Each invitation stands alone. Weather changes the scene, never whether the day's main activity works.

| Day | What draws you out | What you do | What changes |
| --- | --- | --- | --- |
| 1 · A little left behind | After watering, Clover perches on the far gate. “Someone left a planter by the market path.” | Pull two ripe radishes from a small inherited planter. Take them to Bramble, sell them, or keep them. | Bramble introduces the picnic table and offers a pot of cress to take home, even if you arrive empty-handed. |
| 2 · A blue feather | Pip's first letter mentions a flash of blue by the cottage path. Clover hops ahead and looks back. | Follow her past the mailbox or spot the disturbed leaves yourself. Lift them to find a folded seed packet. | A pansy seed goes into the shared box. Clover lands beside the opened packet and sings. |
| 3 · The first cutting | Green shoots spill over the pot. Bramble has set out bread at the market. | Snip cress with the shears. Offer a cutting for the sandwiches or keep it. | A contributed sprig appears on the sandwiches. Bramble saves you a place on the blanket either way. |
| 4 · Ripples | A line of ripples breaks the pond surface. “Something's nudging the cork by the reeds.” | Try the existing rod or sit close to watch a fish jump. In rain, follow the splashes under the bank. | The fish leaps once on approach. A successful catch still uses the existing fish record. No catch is required. |
| 5 · Blossom Hop | Clover lands by the first flower flag. The calendar already names the other stops. | Pick a direction and visit any unvisited flag. The route introduces the Mole Road and market green. | Existing festival progress and rewards apply. If all flags are found, point out where to place the blossom bunny. |
| 6 · A seat for a friend | Burdock leaves a half-finished bird perch and a note by the round Mole Road door. | Choose a spot by the cottage or pond and fit the perch there. Preview the view before choosing. | Clover tries it immediately. The perch stays and can be moved between the two spots for free. |
| 7 · Room on the blanket | A checked cloth goes up beside the market picnic table. “Bramble's put the kettle on. Come as you are.” | Join Bramble for tea, bring spare produce if you like, and choose a toast to a friend or the garden. | Bramble recalls one thing the group did. The cloth stays on the table. He hints at tomorrow's outing. |

### Keep the opening forgiving

- **Day 1.** Finish the guide after watering with “The garden can grow while you explore. Follow the path through the far gate.” Keep sleep instructions at the cottage door. The planter works before planting and with the guide disabled. Keep its contents separate from bed state and harvest unlocks. In [GuideCard](../src/ui/guide_card.gd), test early selling and opening the planter before digging. Neither should skip the planting lesson.
- **Days 1–3.** Use a single starter pot outside the build grid. If nobody visited Bramble, deliver the same pot to the cottage on Spring 2. Show sprouts then, ready on Spring 3 even after frost. Make the pot visibly sheltered. One cutting per save, available until picked. This trial avoids changing the hundred-species catalogue, normal crop timers or the first regular harvest's market unlocks.
- **Days 3 and 7.** The cutting is a shared story item. Bramble can accept it on any later visit. Show exactly what will be given before consuming it. Never spend promised produce. Keep the tea scene separate from the four paid picnic recipes and their display slots. If the player skipped everything, Bramble remembers the day they moved in.
- **Days 5–7.** Keep Blossom Hop's existing Spring 5–9 window. The perch project and tea invitation remain available after their introduction. Show missed invitations at their locations without piling old prompts onto the next morning. At night use lanterns, and in bad weather move the blanket under the stall awning.

## Discoveries beyond the first week

The original ten discoveries reuse existing landmarks and collections. Summer adds two more. A gardener can follow the clue in the calendar or come across the scene while out on another errand.

| Discovery | Eligible when | Interaction and payoff |
| --- | --- | --- |
| A folded packet | Cottage path is accessible | Search one of three leaf piles for a rotating common seed. |
| Rings in the water | Any weather | Watch the pond jump or cast. Reuse Day 4. |
| Rain concert | Rain or drizzle | Find a croaking frog under the bank. It answers when you wave. |
| Windblown ribbon | Wind | Trace scraps to the market sign and return the ribbon to Pip. She ties it to her stall. |
| Fog bells | Fog | Follow paired bell sounds and visible swaying stems to a hidden flower by the Mole Road. Take a picture if you like. |
| A sunny visitor | Sunny, above 55°F, 7 am to 6 pm | Clover points out a flower patch. Release the visitor to bring other familiar butterflies from this season to the patch until dusk. |
| Tea for two | Bramble's stall is accessible | Sit for a short story about a crop the group has grown, with a fallback for new gardeners. |
| A feather for the perch | Perch installed | Follow Clover to a loose feather, then tuck it into the perch roof. She returns to inspect it. |
| Lantern walk | Any weather, from 8 pm | Follow the Mooncaps. After all lights, reveal a miniature in the lit frame. Once all three scenes are known, follow dancing fireflies between two paths. |
| Birdbath | Summer sun, cloud or heat, at least 70°F | Fill the bowl by the cottage flowers. One to three robins visit. |
| Moonflowers | Summer evenings without hail or storms | Wave after 8 pm to bring moths out of flowers along one of three paths. |
| A gardener's eye | Any weather | Find a miniature beyond the far gate. Choose which of the three earned scenes to leave on display. A photo is optional. |

### How tomorrow is chosen

1. On a fresh save, set the first invitation when creating Cottage Hollow. At each new day choose after overnight growth and before generating morning notes, saving or sending the day to guests. Never roll again on load.
2. Through Spring 7, select the authored invitation. On Spring 5, use the festival's own message. From Spring 8, filter by season, weather, reachable landmarks, time window and completed one-time changes. Only advertise timed activities with their hours. Replace expired clues with a quiet observation.
3. Exclude the last three offers, including skipped days. Weight weather-specific events twice, a change of area three times, a change of action twice and an unseen invitation three times. Use the saved weather seed, place and local date with a stable ordering of IDs. Five options are always eligible, so the three-day exclusion leaves at least two choices.
4. Save the selection and outcome. A missed ordinary event returns to the pool later. Never duplicate a permanent reward. A repeat visit should have a small variation, such as a different fish, song or view.

Only promise a specific next-day event at tea if the selection can be guaranteed. Otherwise use a forecast hint such as “Rain tomorrow. Listen by the pond.”

## Clover as a companion

Keep her existing friendship, follow behavior, photo recognition and every-third-gardening-day seed gift. The folded packet is a separate find. Existing gifts still arrive if nobody follows her.

| State | Visible behavior | Exit |
| --- | --- | --- |
| Following | Stay beside the last gardener. Occasionally glance toward an available discovery. | Offer once when the player finishes tending or approaches a clue. |
| Inviting | Chirp twice, tilt her head and hop toward a landmark. Show “Show me” on focus using the bound interact action. | Accept to start. Walking away returns her to normal. A wave near her can repeat the offer. |
| Leading | Fly in short hops along authored path points. Turn and wait within sight at junctions. | Pause if the player falls behind. Resume on approach. Return to following if they turn back. |
| Waiting | Perch beside the find, clear of the interaction target. | Any player can finish the discovery. |
| Celebrating | Sing once and inspect the changed scene. | Return to following or rest briefly at the installed perch. |

Use a visible head turn, contrasting feather and optional text for every audio clue. Honor reduced motion with shorter flights and longer rests. Never steer the camera, block tools, steal the interact action from a nearby door or require chasing a moving target. If Clover has not been met yet, the landmark and calendar clue still work.

In co-op, the first player to accept leads the outing with Clover. Another gardener watering a bed cannot interrupt the route. Everyone can see the bird and complete the find. If the leader disconnects, release the route and leave the find available. Returning after a save restores the invitation or completed scene without replaying rewards.

## Implementation order

### 1. Playable Spring 1–3

- [x] Save [opening outcomes](../src/garden/first_days.gd) with each garden and shared inventory in [Market](../src/garden/market.gd). The saved local date identifies each authored invitation. Random selections and recent history belong to phase 3.
- [x] Validate claims in [Session](../src/net/session.gd), send one patch for the outcome and inventory, and save. Reject stale or simultaneous duplicate claims.
- [x] Add [three opening scenes](../src/world/first_days_view.gd), the guide handoff and a calendar clue. Reuse Pip's existing welcome letter and gift.
- [x] Lead the group from the mailbox to the packet in [World](../src/world/world.gd) and [Clover](../src/world/clover.gd). Share the leader and waypoints while animating locally.
- [x] Play through the invitations, skip ahead by sleeping at the cottage, and check that the cutting and shared rewards survive a reload.

**Playtest notes.** The inherited radishes sold for 20 coins without advancing harvest unlocks. Clover's original landing obscured the packet, so she now waits across the path. The cress remained available after skipping both earlier outings. The guided route is short and the sandwich handoff ends quickly. For the next human test, watch whether players spot Clover without the calendar and turn around to see the sandwich on the stump.

### 2. Finish the week

- [x] Add the pond encounter, festival handoff, movable perch and tea gathering. Bramble remembers an earlier outing and welcomes late visitors and empty baskets.
- [x] Walk the routes through the existing landmarks without jumping. Keep the new props outside the build grid. The perch previews at the two actual sites, and Clover will come back for a photo.
- [x] Include the week's choices in the garden snapshot for new guests and saved games. Keep the perch and toast in Cottage Hollow during Mole Road travel.

**Playtest notes.** Two scripted solo runs found all three festival flags, placed the perch by the pond and chose different toasts. The first pond approach could miss the leap, so the fish now waits for a view of the ripples. A saved Spring 7 garden still had its daisy and donated radish recorded after reloading. Moving the perch to the cottage on Spring 8 cost nothing.

On Spring 7, tea starts at Bramble's stall. The checked blanket is beside the picnic stump in fair weather and at the awning in bad weather. A toast to friends leaves a blue bow, and a toast to the garden leaves a daisy. Either choice belongs to the whole group. The first player to toast decides. In the next human test, check whether players notice the optional contribution before choosing and whether the free move makes trying both perch sites inviting.

### 3. Make later days varied

- [x] Implement filtered selection, recent history and all ten discoveries. Check single payouts on reload.
- [x] Migrate older saves without resetting progress. Initialize the current eligible day only. Keep the perch and tea available and skip the introductory tutorial for established gardens.
- [x] Run a full spring simulation across several weather seeds. Review repetition, inaccessible events, reward totals and long stretches in one location.

#### Spring playtest

The rendered solo run used forecast seed 1, a pond perch and accelerated hours with normal overnight transitions. All 21 later invitations were completed alongside planting, watering and harvests. The script knew the routes. It checks reach, prompts and outcomes but cannot tell us how quickly a new player will read a clue or whether waiting until dark feels worthwhile.

| Days | What happened |
| --- | --- |
| 8–14 | A packet, a lantern walk, a frog, tea, a butterfly, the ladybug miniature and another frog song. The evening walk gave the day a different rhythm. |
| 15–21 | A feather for Clover, pond rings, a second packet, fog bells, a new butterfly, tea and the frog miniature. Switching the display back to the ladybug made the earlier visit matter. |
| 22–28 | Pip's ribbon, a second Mooncap, two butterfly outings, a seasonal fish, a third packet and a lettuce story. The ribbon left a visible change on a familiar trip to market. The fourth butterfly catch prompted the group flight change. |

[Discovery tests](../tests/discovery_tests.gd) run 64 forecasts with and without a perch. Across 2,688 later days, gardens offered 7–10 distinct types with a perch and 6–9 without. No type recurred within three days. No area category appeared more than twice in a row, though different categories can share a walking route. The packet gave 1–5 common seeds per spring with full participation. Outings gave no coins. Pass `-- --verbose-spring` to the test scene for individual sequences.

Watch repeat pond and tea visits in the next human test. Both are short once the route is known. Check whether players linger to fish or trade, and whether a new story about their own harvest is enough reason to return.

### 4. Seasonal projects and neighbor memories

[Seasonal projects](../src/garden/season_projects.gd) run alongside daily outings in Cottage Hollow. A find leads to a conversation after one night. The first player to choose decides for everyone. After another night, anyone can finish the project at its destination. No produce, coins or permission to trade are needed. Completing a project counts like one favor for friendly greetings without changing the request economy. The stall keeps a **Remember together** button for each shared memory.

| Season | Earliest starts | Choices and outcomes |
| --- | --- | --- |
| Spring | 10, 16, 22 | Sow a flower bed with Pip, launch Wren's kite, call a tenant to Burdock's birdhouse. |
| Summer | 1, 8, 15, 22 | Light Bramble's supper path, grow sunflowers for finches, play Wren's chimes, fly a signal for Burdock's brother. |
| Autumn | 1, 15 | Illuminate the cottage path and shelter a dormouse. |
| Winter | 1, 15 | Copy the sound of ice in glass and build a cedar shelter. |

Only one project is offered at a time. A newer invitation can replace an untouched find. Skipped finds remain eligible later in the same season and next year. Picking one up reserves it even across seasons. Completed projects stay in the garden permanently and never pay out again.

#### Two-season review

The scripted solo route used forecast seed 1 and a pond perch. It advanced the clock through nights, walked between landmarks and selected actual stall buttons. The strongest moment came on Summer 9. Pip remembered the violet stars chosen in spring and asked whether the finches deserved a meal too. Three summer conversations reflect earlier decisions. Bramble has new summer tea stories even if the player skipped spring.

Two issues surfaced in the first run. Wren's chimes shared a message with the duet bell, and a completed lantern collection could lead to the miniature frame on consecutive days. The chimes now send a separate tune. After completing both collections, lantern walks visit two Mooncap sites instead. The second run followed the fireflies from the cottage to the pond and then, on another night, from the pond to market.

Across 64 weather seeds with and without a perch, summer offered 8–12 daily types with the perch and 8–10 without. Both summer encounters appeared in all 128 simulations. The simulation assumes full participation, which retires the ribbon and fills collections. Both choices for all eleven projects were exercised separately. For a human test, watch whether players spot the second calendar clue and voluntarily go back to a neighbor after the object appears. The scripted run used accelerated time and muted sound, so it cannot judge waiting or the chime mix.

## Release checks

| Test | Passing result |
| --- | --- |
| Fresh solo garden | Watering ends the lesson without directing the player to bed. There is a harvestable item on Day 1 and a guaranteed cutting by Day 3. |
| Ignore everything until Day 7 | Tea works with empty hands. The perch and pot remain available. No backlog of notices appears. |
| Discovery first, guide off, muted sound or reduced motion | Each featured scene is findable. No mandatory audio, camera movement or timed chase. |
| Two guests reach a packet together | One reward, one completed scene on all peers. Reconnecting and reloading cannot duplicate it. |
| Travel, sleep and reload mid-route | The home date, find and persistent changes survive. Clover returns to a valid state. |
| Economy and regression | Verify normal crop growth, stock unlocks, Clover gifts, mail, festival rewards, picnic recipes and neighbor stories against existing behavior. |

Extend [garden tests](../tests/garden_tests.gd), [place tests](../tests/place_tests.gd) and the [co-op harness](../tests/coop_peer.gd). Use [scripted playtests](../tools/playtest.sh) for visual checks. Advance through real night transitions for progression tests because the direct day jump skips overnight processing.

For the first human playtest, watch five new players without directing them. Record where they go after watering, when they first choose sleep, whether they lose Clover, and what they remember the next day. Aim for four of five to leave the bed area voluntarily on Day 1 and three of five to recall a specific reason to return tomorrow. Ask whether any invitation felt like an obligation. Adjust clues and pacing before increasing rewards.
