# Garden Gnomes · UI and menu audit

26 December 2026 · Godot 4.8 · dev at `51635b2` plus the local Play and games, picnic and cottage pieces

**Keep the five top tabs and give Inventory one job.** Show what the garden shares and what the player can do with it here. The painted icons, readable names, live previews and green action buttons already work well. The biggest improvements come from opening the expected page, distinguishing supplies from recipes and keeping the selected item in view.

## First fixes

| What I tried | What happened | What should happen |
| --- | --- | --- |
| Visit Wardrobe, close the menu, take the trowel and press **I** beside a bed. | [The trowel says “I choose”](menu-audit/tool_hint.jpg). [Wardrobe opens](menu-audit/return.jpg). | When the prompt offers seeds, jump to the equipped packet. With the basket, open Harvest. Otherwise remember the last stock page. Keep Tab as the way back to the last activity and preserve the unread morning news shortcut. |
| Start a garden with two kinds of seeds. | [Two radishes appear on the first tile](menu-audit/seeds.jpg), the names don't fit and the rail says 2 for 12 radish and 6 lettuce seeds. | Draw each illustration once, with the name underneath and count in the corner. Use total units for all four stock badges. Show “18 seeds · 2 kinds” in the page heading when useful. |
| Keep only four Red Velvet seeds. | [Seeds reads 0 beside four usable seeds](menu-audit/variety.jpg). All omits the variety. Browse all plants swaps the contents while Inventory → Seeds stays highlighted. | Include every positive stock entry in All, including saved, homebred and mystery packets. Filter Plant now by suitability. Keep known but depleted varieties in Journal. Browse all plants should select Journal → Plants. |
| Bottle two jars and carry the basket with no crops. | The toolbar says “Empty for now” while Harvest counts two jars. | Use the same crop and jar summary in the basket and Harvest. Leave honey out of bulk crop sales as today. |
| Select Framed pressed bloom, switch to Materials and return to Craft. | [Seats and tables returns to the top while the flower remains selected](menu-audit/revisit.jpg). Right on the controller switches to Bench. | Restore the selected recipe, filling, filter, scroll and focus together. Re-enter at that item. If a friend uses the last one, move to the nearest available item and explain what changed. |
| Select a hopping round inside the cottage. | [Place it is enabled](menu-audit/indoor_before.jpg). Pressing it closes the menu, then “Step outside to place this” appears. | Mark it **Outdoors only** before the press. Keep browsing available. Apply the same check to Place it after crafting and show **Cottage wall** on hanging pieces. |

The first fixes are local to [menu routing](../src/ui/garden_menu.gd), [HUD entry](../src/ui/hud.gd), [seed tiles](../src/ui/journal_card.gd), [basket wording](../src/garden/garden_words.gd), [craft selection](../src/ui/craft_page.gd) and [placement checks](../src/player/builder.gd). Reuse the builder's eligibility rules for the menu. Keep final validation in the garden.

## Inventory design

Keep one shared stock across gardens. Leave the eight tools on the existing toolbar. Use four pages of items with **Craft** immediately below them, separated by a rule. Put **Wardrobe** under **Game → My gnome**, with the same entry on the title screen. That keeps the personal outfit out of shared stock and leaves every top-level shortcut in place.

| Page | What to show first | Primary interaction |
| --- | --- | --- |
| Seeds | Equipped packet, number left, planting fit and spacing. Keep All, Plant now and Varieties. | Equip the selected packet. Offer the full growing guide in Journal. |
| Harvest | Named requests, number needed, spares and current spare value. Pair each item with its uses. | Show the request or matching recipe. Hand over and sell at the stalls. |
| Materials | Amount in the shed and where to gather more. Keep the useful tool shortcut. | Show recipes using this ingredient, or take its tool. Still let players look up missing materials. |
| Decorations | One compact grid of finished pieces, including each filled variant. Show the quantity and where it can go. | Place the exact piece, or open its recipe to make another. |
| Craft | Recipes by shelf, accessible without typing. Offer **Can make** and **New** when relevant, plus search by name or ingredient. | Show the exact cost, make one and keep **Place it** beside **Craft another**. For missing ingredients, take the player to that material. |

Use the same selection behavior throughout. A stitched edge marks the selected item while a dark ring marks keyboard or controller focus. Arrows preview. Enter or A on a tile moves to its action, as it already does in Craft. A second press commits. On Seeds, A currently leaves focus on the packet. Keep mouse selection and the explicit action button. Show the action hint for the focused control.

### Why simplify Decorations and strengthen Craft?

[Five different finished pieces already require scrolling](menu-audit/stock_decorations.jpg) because each shelf starts a new row. A continuous four-column grid would fit those five in two rows. Let players narrow a large collection by shelf or by what they can place here.

Craft has the opposite problem. A new garden shows **72 recipes** and discovering all materials brings it to **90 across nine shelves**. The full list was 4,416 logical pixels high in a 487-pixel view at Largest. A shelf picker gets a controller user directly to **Play and games**. Page Up and Page Down already jump shelves on a keyboard, but the footer doesn't teach this.

![The Peapod seesaw at Largest. The recipe panel has a separate scrollbar and the willow cost is below the fold.](menu-audit/large_peapod_seesaw.jpg)

Lead with “Burdock teaches this after 3 favors · 0/3”, location and ingredient counts. Put the story after them. Keep requirements visible or make the details pane scrollable with the right stick. A disabled “Not learned yet” repeats the heading. **See Burdock** could open his entry under Neighbors. His third favor now teaches both the moon gate and the seesaw, so show both in the same place.

Keep Build quick for repeated placement. Its strip shows up to five shelf names and uses “next” for both shelf and piece. Label the inputs **Change shelf** and **Next piece**, with arrows at hidden edges. Show **Place owned** and the next coin price distinctly when an item can be crafted or bought. When a craft-only piece runs out, offer its exact recipe. Use a controller binding available in Build, where D-pad Down is not the usual Inventory shortcut.

### Make Harvest useful before the walk to market

![Harvest currently gives a whole-stack quote and an anonymous request, while the honey price is per jar.](menu-audit/stock_harvest.jpg)

In this example, “6 radishes · Pip wants 2 · 4 spare · 37 coins at Bramble” answers the player's question in one place. The current 55-coin quote is for all six. Use [the market's quote for the spare count](../src/garden/market.gd), since prices fall during a sale. Label honey prices per jar. Give Today, Harvest and Bramble the same wording.

Bulk crop sales and picnic recipes protect requests. Single sales and decorative crafting can still use requested crops. Show what will remain before spending the last requested items. For example, “Wren wants 2 tulips. This vase uses all 3.” Offer another flower first, then an explicit override if wanted. Keep these choices with the player.

## The rest of the menu

- **Title and wardrobe.** Keep the character preview and the first focused play button. With a save, use “Continue alone” with the garden and date beneath. Explain that Host opens that same garden. Use “Wardrobe” in both places and add “Changes save as you go.”
- **Today and Places.** The opening guide points to the bed while Today also offers the outing. Keep the active guide step first and put optional discoveries below. Link each request to that crop or its seed page. Add current story clues and the next favor reward to Neighbors. Keep travel at the Mole Road.
- **Journal.** Keep the rotating previews, painted portraits and discovery silhouettes. The Wildlife total mixes visitors, bugs, birds and local finds. Zen already has a tick beside a 0/227 counter. Show progress per group and label companions separately. Give the Journal and Seeds separate search and selection histories.
- **Game and co-op.** Label the shortcuts page “Key guide” or “Button guide” and the editable page “Controls”. Put text size and Words on paper together under Comfort, or point there from View. Mark shared inventory and personal appearance clearly. The build permission also controls crafting, so say “Friends may craft and build”. Show “Time paused” solo and “Garden time continues” when playing together.

## Verification and next playtest

I used an isolated copy with a fresh garden and staged stock, requests and unlocks. The review covered 44 screen states, including Bramble’s and Pip’s stalls, the HUD, Build, title and menus. All 24 in-game pages fit their outer bounds at 1280 × 720 with Largest text. The 12 new icons loaded successfully. The [polish suite](../tests/polish_tests.gd) reported 5,308 checks and zero assertion failures. Its wardrobe test also logged seven RPC errors for simulated peer 77. I used scripted controller input and did not test a live guest or observe first-time players.

Ship the first fixes together. Then try the Harvest and Craft changes with a new player and a returning player. Test both mouse and controller at Usual and Largest. Watch for backtracking, guesses and accidental spending.

- [ ] Change hats, then equip lettuce from the bed without visiting Wardrobe again.
- [ ] Find and equip the last four Red Velvet seeds without knowing which filter holds them.
- [ ] Name who wants the radishes and how many can be sold without leaving the menu.
- [ ] Find the seesaw without typing, identify its teacher and read both ingredients.
- [ ] Make a framed flower, check another material, then return to the same recipe and flower.
- [ ] Choose something that fits the cottage without being sent back outside.
- [ ] With a friend, change build permission and use the last shared item while the other player is looking at it. Verify the person browsing retains focus and gets a clear explanation.

