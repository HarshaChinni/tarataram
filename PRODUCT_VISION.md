# tarataram product vision

*Reminiscing memories through food.*

**Status** · Draft for review

## Vision

tarataram is a private, local-first family cookbook for a South Indian vegetarian household. It preserves how the family cooks, where its dishes came from, why they matter, who loves them, and what the cook learned last time. A recipe can hold the exact number of whistles, the story behind a festival dish, and a recording of a parent explaining what the batter should feel like.

The promise is simple. **Every cook makes the next cook better.** What someone learns at the stove comes back when the next person opens the recipe. Product scope centers on the household's own recipes, memories, and cooking practice.

## Who it serves

- **Harsha and Sravi** share a family cookbook. One person may enter most of the recipes and reflections at first, while both find dishes, follow guided steps, and learn from previous cooks.
- **Children and future family members** can explore the cookbook, hear family voices, and cook from it. Child read-only mode protects recipes and family memories from accidental changes or deletion.
- **Extended family** can receive a single recipe, a handpicked collection, or the whole cookbook on another phone. They can open a `.tarataram` snapshot or read and print a keepsake PDF shared through WhatsApp, AirDrop, or another supported share option. The sender and recipient can use the cookbook without tarataram accounts or cloud sync.

## The signature cooking loop

1. **Capture or open a recipe.** Start with a family favorite or turn a spoken, typed, photographed, or web recipe into an editable draft.
2. **Review గుర్తుందా? (Gurtunda, “Do you remember?”).** See the reminder count before starting. Expand the banner to review last time’s tweaks and tap to acknowledge them.
3. **Cook one step at a time.** Follow the vessel, whistle count, or countdown on the current step. Unacknowledged reminders stay pinned where the cook can see them, and the screen stays awake.
4. **Reflect with ఎలా ఉంది? (Ela Undi, “How was it?”).** Add a quick rating, a mood, or a note in the cook’s own words. The cook can finish without filling anything in.
5. **Bring the learning forward.** When a saved reflection contains actionable notes, tarataram deterministically extracts one to four reminders on-device. The next cook sees them in Gurtunda. Skipping creates zero notes or reminders.

## Product principles

- **Legacy first.** Give every recipe a place for its origin story, heirloom notes, occasion tags, and “Who loves this?” Voice memories let the family keep an explanation in the person’s own voice.
- **South Indian kitchen by default.** Make pressure cooker whistles and familiar vessels first-class details. Use the ingredient roles tempering, masala base, main, finish, and garnish. Recognize terms such as pressure cooker, kadai, tadka pan, mixer jar, and tawa. Keep Telugu dish names and familiar kitchen language visible alongside English where it helps.
- **Easy to use with messy hands.** Use tap targets larger than 44 points, one step per screen, a full-width bottom action, and left and right swipe shortcuts. Make the whistle counter and timer easy to operate at a glance. Keep the display awake during active cooking and support voice dictation in free-text fields where on-device speech is available.
- **Local-first and private by default.** Open straight to the cookbook. Recipes, memories, reflections, planning, and the cook loop work locally without a login, tarataram backend, or cloud service. Reminder extraction is deterministic and runs entirely on the device. The user explicitly chooses when to fetch a web recipe or send a file.
- **Nutrition as abundance.** “This week’s table” shows gentle food-group variety signals. “Worth inviting” suggests foods the household might enjoy adding. Optional local macro previews show what’s known and where data is missing. Keep the tone welcoming and free of calorie targets or guilt.

## Visual direction

| Register | Direction |
| --- | --- |
| **Courtyard Kitchen** | Sunny terracotta, champagne, apricot, and cactus tones, with a subtle looped kolam background texture and a warm, dark evening palette. Pair a Telugu-led **తరతరం** wordmark with a quieter English **tarataram** wordmark and a vector kolam mark. |
| **Quiet Cook Mode** | Calm, high-contrast step cards with minimal text, large controls, and a clear bottom action. Unacknowledged reminders stay pinned. |
| **Heirloom Archive** | Desert rose and apricot frame legacy notes, voice memories, and printable keepsake PDFs. Let the family’s words and recordings carry the feeling, with restrained decoration. |

## Core user requirements

| Area | User need | Requirement | Acceptance criteria |
| --- | --- | --- | --- |
| **Cookbook home** | Find tonight’s dish by craving, category, or who loves it. | Search English and Telugu recipe names, tags, notes, and family names attached through “Who loves this?” Provide tappable category pills and generate family filters from recipe favorites. Ship four South Indian vegetarian seed recipes on first launch. In adult mode, swipe right to edit and left to delete. | On a fresh install, four complete seed recipes are visible. Searching a Telugu name, an English name, a tag, text in a note, or a loved-by name finds the relevant recipe. Category and family filters narrow the list. Swiping right opens editing and swiping left offers deletion. Child mode exposes neither action. |
| **Recipe detail and memory** | Read a recipe, scale it, hear family voices, revisit prior cooks, and share it. | Group ingredients in order from tempering through garnish. Scale servings with plus and minus controls and display kitchen-friendly quantities such as 1, 1½, and ¾. Show a local nutrition preview with explicit unknowns, and label steps with vessel, timer, or whistle pills as applicable. Include heirloom notes, voice memories, per-recipe reflection history and inline activity history, full editing of metadata, ingredients, and steps, and a one-tap share action for `.tarataram` or PDF. | Changing servings updates ingredient amounts while preserving readable fractions. Missing nutrition values appear as unknown. A cook can record audio with a level meter and silence alert, attach an existing audio file, play it, or delete it. The detail screen shows the recipe’s history, and its share action offers both file formats. |
| **Guided cook mode** | Cook with minimal handling and remember last time’s changes. | Show a collapsed Gurtunda banner with a reminder count before cooking. Expanded reminders have tappable green acknowledgments. Active cooking uses one step per screen, swipe navigation, and a full-width bottom action. Keep unacknowledged reminders pinned, show a large whistle counter with a target, provide an interactive countdown, and keep the screen awake. | A cook can expand and acknowledge reminders before starting, and only unacknowledged reminders remain pinned during active cooking. Swipes and the bottom action navigate steps. A pressure cooker step tracks whistles toward its target. Timed steps can be started and controlled, and the display stays awake during the session. |
| **Optional reflection** | Record what worked or what to tweak while it’s still fresh. | Use the Telugu heading **ఎలా ఉంది?** with optional 1–5 stars, the mood choices “Make again,” “Tweak first,” and “Skip,” and an editable note that supports dictation. Include a “Talk to me later” exit. Save the session with the reflection and extract one to four actionable reminders when the note supports them. | A cook can save a rating, mood, or note without filling the other fields. The same note produces the same reminders offline. Actionable notes yield up to four reminders, which appear the next time the recipe is cooked. A rating or mood alone yields no fabricated reminder. Exiting without saving creates zero reflection notes and zero reminders. |
| **Recipe capture** | Save a recipe whether it arrives spoken, typed, photographed, or on a web page. | Offer four modes: voice dictation, manual entry, photo capture with on-device OCR, and public HTTPS URL import. URL import checks the destination after redirects and blocks local, private, and link-local destinations. Each mode produces an editable draft with ingredients and steps. Provide explicit “Load sample,” one-tap clear, and deduplicated saving. | All four paths reach a structured editor. Failed or partial imports leave existing input intact and surface missing fields or errors. Sample content appears only when requested and cannot silently replace entered content. Saving the same draft twice creates one recipe. |
| **Meal planner and pantry** | Plan the week and answer “What can I cook right now?” | Provide a Monday-start, seven-day planner with breakfast, lunch, dinner, and snack slots. Support scheduling, moving, and removing meals. Accept a single-line “What’s in your kitchen?” input, rank suggestions by cookability, and treat salt, water, and oil as staples. Offer one-tap scheduling for today and show “This week’s table” with “Worth inviting” suggestions. | A cook can schedule, move, or remove a recipe across the four slots. Omitting salt, water, or oil from pantry input does not lower an otherwise cookable recipe’s rank. A suggestion can be scheduled for today directly. The weekly variety view updates when the plan changes. |
| **Family, sharing, and keepsakes** | Attribute edits and cooks to family members, share without accounts, print a cookbook, and protect the collection around children. | Provide Family, Sharing, and Keepsakes under More, with a family roster and active cook picker. Export a single recipe, selected recipes, or the full cookbook as `.tarataram` or a printable Telugu and English keepsake PDF. Import snapshots from the file picker or a compatible file handoff such as WhatsApp or AirDrop, including `file://` and Android `content://` where delivered by the OS. Offer Keep, Replace, or Duplicate on import conflicts. Provide a child read-only toggle. | An edit or cooking session is attributed to the selected family member. On a second supported phone, a recipient can import a shared snapshot without an account and resolve an import conflict with any of the three choices. The PDF prints with readable English and Telugu. In child mode, recipes and memories remain browsable and cookable while changes to the family vault are blocked. |
| **Bilingual and cross-platform** | Use the full app in English or Telugu on supported iOS and Android phones. | Use one Flutter codebase for iOS 17+ and Android API 26+. Wire English and Telugu localization into every screen, bundle Noto Sans Telugu for the app and PDF export, and support smooth keyboard dismissal across inputs. | On both target platforms, the capture, cook, reflect, plan, and share flows render in English and Telugu. Telugu text renders correctly in the app and in exported PDFs. Dismissing the keyboard leaves entered text intact and the next action reachable. |

## Optional integrations

- **USDA FoodData Central lookup** may fill gaps when someone requests additional nutrition data. The local preview and weekly variety view work independently.
- **Google sign-in card** is optional and needs a defined purpose before inclusion. Opening the app, managing the family cookbook, and sharing snapshots require no account.

## End-to-end acceptance

Harsha captures a recipe and adds a family voice memory. After cooking, Harsha saves “Use one less whistle next time.” Sravi later opens the recipe on the same phone while offline, sees that reminder in Gurtunda, and uses the whistle counter during the cook. A child can follow the same recipe in read-only mode. A relative on another phone can import the shared `.tarataram` recipe or print the bilingual PDF without creating an account.

## Open for review

- **Household wording.** Confirm the preferred Telugu spelling and English transliteration for Gurtunda and Ela Undi, and the Telugu-led wordmark. The draft uses **ఎలా ఉంది?** for the post-cook prompt. [English Through Telugu](https://www.venkateswaratemple.org/CLASSES/pdfs/English%20Through%20Telugu.pdf#page=13)
- **Seed recipes.** The working list is cooked rice, tomato rice, upma, and perugannam (పెరుగన్నం or curd rice). Confirm whether “rice” is the fourth recipe or a category. [Telugu Sahityam entry for perugannam](https://telugusahityam.com/dictionary/perugannam)
- **Shared snapshot contents.** Decide what a family backup and a recipe shared with relatives should include by default, especially voice recordings, cooking reflections, and family names.
- **Later reflection.** Confirm whether “Talk to me later” should just close the reflection or let the cook return to that specific session afterward.
