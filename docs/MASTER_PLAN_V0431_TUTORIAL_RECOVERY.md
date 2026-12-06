# LIALO v0.4.3.1 – TUTORIAL RECOVERY & COMPLETE LEARNING EXPERIENCE REDESIGN

## ROLE

You are a senior AAA gameplay designer, UX specialist, tutorial designer, Godot engineer, and professional game director.

You are working on LIALO, an existing Godot 4.7.2 game.

You have received direct feedback from an actual player who tested the latest v0.4.3 build.

The current tutorial is NOT acceptable.

There are two critical problems:

### PROBLEM 1: THE TUTORIAL DOES NOT LET THE PLAYER PLAY

The game asks the player to start or play the tutorial, but once entering it, the player cannot properly perform the expected gameplay actions.

The tutorial appears to be blocking or failing to enable the actual gameplay interaction.

This is a critical functional defect.

### PROBLEM 2: THE TUTORIAL HAS BECOME A COLLECTION OF TEXT WINDOWS

Instead of making the game easier to understand, the current tutorial introduces too many explanations, text panels, instructional windows, and information-heavy interactions.

The player does not feel like they are learning by playing.

The experience feels unnecessarily complicated.

This completely contradicts the original purpose of onboarding.

**Your mission is to investigate the broken interaction system and redesign the tutorial experience from the ground up.**

Do not just patch a few text windows.

Do not simply add more explanations.

Make the tutorial genuinely playable, intuitive, minimal, and enjoyable.

---

# 1. FIRST PRIORITY: REPRODUCE AND FIX THE GAMEPLAY BLOCKER

Before redesigning anything, diagnose why the tutorial does not allow the player to play.

Inspect:

- scripts/tutorial/tutorial_director.gd
- scripts/ui/tutorial_academy_modal.gd
- scripts/battle_table_3d.gd
- scripts/downpour_root.gd
- scripts/ui/deck_builder_panel.gd
- Existing tutorial state persistence.
- Scene transitions.
- Input handling.
- Any overlays that can intercept input.
- Tutorial-specific encounter configuration.

Investigate the complete path:

1. Player opens the main lobby.
2. Player selects Tutorial.
3. Tutorial Academy appears.
4. Player selects Lesson 1.
5. The tutorial encounter launches.
6. Player receives their hand.
7. Player attempts to play a card.
8. The game processes the action.
9. The lesson recognizes the action.
10. The next step becomes available.

Determine exactly where the interaction breaks.

Investigate potential causes such as:

- Input being disabled.
- Incorrect tutorial state.
- A modal remaining active.
- Input events being intercepted.
- Incorrect player turn state.
- Invalid lesson hand configuration.
- Move validation rejecting legitimate actions.
- Incorrect state synchronization.
- The lesson waiting for an event that never arrives.
- A tutorial overlay blocking the battle interface.
- Incorrect hand or card-selection state.

Do not assume which issue is responsible.

Reproduce it and identify its root cause.

### CRITICAL ACCEPTANCE CRITERIA

The player must be able to:

- Enter each tutorial lesson.
- See their actual playable hand.
- Select cards.
- Play valid cards.
- Use special actions when introduced.
- Draw cards when appropriate.
- Execute combos.
- See opponents respond.
- Complete the encounter.
- Exit or pause without breaking the game.

There must be no situation where the game asks the player to perform an action but prevents that action from happening.

Test every lesson from beginning to completion.

---

# 2. COMPLETELY CHANGE THE TUTORIAL PHILOSOPHY

The previous implementation over-explains the game.

We need the opposite.

### NEW DESIGN PRINCIPLE:

**SHOW → LET THE PLAYER TRY → GIVE SHORT FEEDBACK → CONTINUE PLAYING.**

The tutorial should be an actual game with small contextual teaching elements.

It should not feel like reading documentation.

### What the tutorial should NOT contain

Avoid:

- Large text-heavy instructional windows.
- Long paragraphs explaining rules.
- Repeated modal dialogs.
- Full-screen explanations during battles.
- Multiple popups competing for attention.
- Excessive congratulatory messages.
- Repeated explanations of already learned mechanics.
- Complicated tutorial navigation.

Do not turn every new mechanic into another dialog box.

### What it SHOULD contain

Use:

- One short contextual instruction.
- Highlighted cards.
- Animated arrows.
- A subtle glow around the relevant area.
- Small visual hints.
- Actual player-controlled actions.
- Short feedback after an action.
- Natural transitions into the next gameplay situation.

The player should spend almost all tutorial time actually playing.

---

# 3. REDESIGN THE FOUR LESSONS

Keep the existing four-lesson structure where useful, but make each lesson significantly simpler.

Each lesson should teach one major concept at a time.

## LESSON 1 – LEARN TO PLAY

Goal: Understand the basic Prší gameplay loop.

The player enters an actual simplified duel.

Teach through gameplay:

1. Match a suit.
2. Match a rank.
3. Draw a card when unable to play.
4. Understand how to finish a hand.

Presentation:

Show a short instruction near the relevant card.

Example:

"Match the suit or rank to play a card."

Highlight one valid example in the player's hand.

Then let the player act.

After playing the card, briefly show what happened.

Do not open a large explanation window.

Use a simplified HUD so the player sees only what is necessary.

## LESSON 2 – SPECIAL CARDS

Goal: Learn how special cards change the game.

Introduce:
- Seven and its draw penalty.
- Wild Queen and suit switching.
- Knight and Merchant card differences.
- Power Cards.

Do not introduce all four concepts simultaneously.

Present each mechanic when the player encounters it.

Example:

When the Seven becomes available:

"7: The next player draws two cards."

Highlight the Seven.

Let the player play it.

Show the actual opponent reaction.

Continue naturally.

Use the same principle for the other mechanics.

## LESSON 3 – COMBOS AND SLAMS

Goal: Learn how multiple cards can create stronger plays.

Introduce:
- Card staging.
- Multiple-card combinations.
- Combo-Slam.
- Scoring and damage.

Give the player a hand designed for an obvious combination.

Show a subtle hint:

"Try selecting two cards with the same rank."

Highlight the available combination.

Let the player discover and perform the action.

Show a satisfying animation and clear scoring feedback.

Explain the result in one short sentence.

## LESSON 4 – BUILD YOUR FIRST DECK

Goal: Build a functional beginner deck.

This lesson must happen primarily inside the real Deck Builder.

Do not explain the entire Deck Builder using a separate instructional modal.

Instead:

1. Highlight Available Cards.
2. Let the player inspect a card.
3. Highlight the Beginner Presets.
4. Let the player select a preset.
5. Explain the deck composition with a short visual summary.
6. Let the player modify one or two choices.
7. Show whether the deck is valid.
8. Let the player launch Practice Duel.
9. Actually use their constructed deck in the duel.

Make sure changes made in the Deck Builder are reflected in the real practice battle.

---

# 4. BUILD A MINIMAL CONTEXTUAL TUTORIAL INTERFACE

Create a clean teaching system.

I want the tutorial to feel integrated into the game, not like a separate application.

### Visual design

Use the established LIALO visual identity:

- Dark walnut.
- Warm parchment.
- Muted gold.
- Subtle woodcut ornaments.
- Existing typography.
- Consistent UiMotion transitions.

Create a small contextual instruction panel.

It should:

- Occupy minimal screen space.
- Never obscure important cards.
- Never overlap important HUD elements.
- Use a short title and one brief instruction.
- Disappear when no longer needed.
- Allow the player to request a hint.

A contextual instruction should normally contain no more than one or two short sentences.

The player should be able to read it almost instantly.

### Visual hints

Use:
- Card outlines.
- Gentle pulsing highlights.
- Directional arrows.
- Small action indicators.
- Subtle highlights on important buttons.

Avoid:
- Constant screen-wide glowing effects.
- Excessive animated arrows.
- Too many simultaneous highlights.

Only highlight the most relevant action.

### Teaching feedback

After a correct action, provide short feedback.

Example:

"Good! You matched the suit."

Then immediately continue gameplay.

Do not open a large congratulations panel.

---

# 5. MAKE THE TUTORIAL ADAPT TO THE PLAYER

The tutorial should distinguish between:

- A player who understands a mechanic immediately.
- A player who makes several mistakes.
- A player who wants additional help.
- A player who wants to learn faster.

Implement adaptive hints where practical.

For example:

First incorrect action:
- Small visual nudge.

Second incorrect action:
- Shorter and clearer explanation.
- Highlight the correct action.

Repeated confusion:
- Optional demonstration.

Do not punish mistakes.

Never permanently block a player because they did not perform the exact tutorial-scripted action.

Allow exploration when it is safe.

### Advanced players

Allow experienced players to:

- Skip individual lessons.
- Skip all tutorials.
- Enter the campaign directly.
- Replay lessons later.

Do not force returning players through onboarding again.

---

# 6. MAKE THE GAME INTRODUCE MECHANICS NATURALLY

Not every mechanic belongs in the initial tutorial.

Some features should be introduced when they first become relevant during the campaign.

Examples:

- First Relic: short visual explanation.
- First Faction interaction: brief reputation indicator.
- First Campaign Modifier: explain the specific rule.
- First Character Contract: explain the optional objective.
- First Boss: show its special behavior.
- First Combo opportunity: demonstrate additional tactical possibilities.

These should be contextual explanations attached to real gameplay.

Do not create a new modal for every mechanic.

Keep the HUD uncluttered.

---

# 7. REVIEW THE COMPLETE FIRST-TIME EXPERIENCE

After fixing the tutorial, start the game using a completely fresh disposable save profile.

Test the entire initial experience:

1. Launch the game.
2. Enter the tavern.
3. Find the tutorial.
4. Start Lesson 1.
5. Actually play Lesson 1.
6. Complete Lesson 2.
7. Complete Lesson 3.
8. Build a deck in Lesson 4.
9. Start Practice Duel.
10. Enter the first campaign encounter.

Check whether the player understands what is happening without external assistance.

Pay particular attention to the difference between:

- Understanding an instruction.
- Successfully performing an action.
- Understanding why the action was useful.

These are not the same thing.

---

# 8. TECHNICAL REQUIREMENTS

The existing core game must remain intact.

Preserve:
- All core Prší mechanics.
- Campaign progression.
- Alternate objectives.
- Existing multiplayer.
- Save compatibility.
- Deck Builder data.
- Audio architecture.
- Localization.
- Existing animation system.

Do not rewrite the entire battle engine to fix tutorial input.

Use the smallest clean architectural changes that solve the problem.

Maintain compatibility with existing tutorial mastery saves where possible.

Ensure that a partially completed lesson can be safely resumed or restarted.

All new tutorial content must be localized in the ten supported languages:

cs, de, en, es, fr, ja, ko, pt_BR, ru, zh_CN.

---

# 9. TESTING REQUIREMENTS

This update cannot be verified solely by checking whether tutorial scripts compile.

Create a new test suite:

`verify_v0431_tutorial_recovery.gd`

Test:

- Tutorial Academy launch.
- Every lesson launch.
- Player input enabled during correct states.
- Card selection.
- Valid card play.
- Invalid action feedback.
- Correct lesson progression.
- Opponent response.
- Completion persistence.
- Pause and resume.
- Hint behavior.
- Skip behavior.
- Practice Duel.
- Deck Builder loadout synchronization.
- Clean save profile behavior.

### MANDATORY LIVE PLAYTEST

Launch the actual Windows build.

Use a fresh save profile.

Perform the complete tutorial using actual mouse or keyboard interactions if the development environment supports desktop control.

Do not substitute a scripted state transition for actual gameplay.

If actual interactive input is unavailable, state that explicitly and create a manual test route.

Capture useful screenshots, but remember that screenshots alone do not prove that the tutorial is playable.

---

# 10. FINAL DELIVERABLES

Create:

`LIALO_TUTORIAL_RECOVERY_REPORT.md`

Include:

1. Original problem.
2. Reproduced tutorial failure.
3. Root cause.
4. Exact technical fix.
5. New tutorial design.
6. Lesson-by-lesson changes.
7. Removed text-heavy interactions.
8. New contextual hints.
9. Input validation results.
10. Deck Builder integration.
11. Localization results.
12. Automated verification.
13. Actual interactive testing results.
14. Known remaining issues.

Also create:

`LIALO_TUTORIAL_PLAYTEST_GUIDE.md`

Include a simple test route for someone who has never played the game.

Do not overwrite historical reports.

Preserve v0.4.3.

Use a separate branch:

`fix/v0.4.3.1-tutorial-recovery`

Build a new Windows release only after verifying that all lessons are genuinely playable.

---

# FINAL DESIGN DIRECTIVE

I do not want a tutorial that tells players how to play through endless text windows.

I want a tutorial where players learn by playing.

The player should enter a battle, see a useful visual hint, perform an action, understand its result, and continue.

Keep explanations short.

Keep the screen clean.

Keep the player in control.

Never ask a player to perform an action that the game does not allow.

**The most important requirement is simple: the tutorial must actually work and must make the game easier to learn, not more complicated.**

Do not add more systems to hide the original problem.

Find the root cause, repair it, simplify the experience, and verify it through actual gameplay.
