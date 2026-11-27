This folder is a Flutter app built by a team. Each member built their screens on their own, without coordinating with the others, and then we pushed everything to one repo on GitHub. The result: the screens are not connected to each other at all, and there is a lot of duplicated code: near-identical screens built by different people, and the same sections (containers, cards, etc.) repeated across many files.

ATTACHMENTS (the app flow)
- Inside this project folder there is a folder called "flow screen". It contains two files describing the same flow:
  - A text file: every screen name and which screen it leads to (name -> name). This is the source of truth for the arrows. Use its names in the table and whenever you talk about screens.
  - An images file: the same flow, but drawn with a picture of each screen. Open this file exactly ONCE, at the very start, only to write your notes from it into CLEANUP_NOTES.md. After that, work only from the text file and CLEANUP_NOTES.md. Never open the images file again unless I explicitly ask you to.
- Read the text file at the start too. If the two files ever disagree about the flow, stop and ask me which one is right.
- If you cannot find the "flow screen" folder or the two files, stop and ask me. Don't search for replacements on your own.

GIT RULES (strict)
- The main branch and GitHub are my only backup. Never break them.
- Never push, never merge into main, and never change main unless I explicitly tell you to in a later message.

SAFE POINTS (I must be able to come back to each of these at any time)
- Point "before-pull": the work currently on my laptop, before anything is pulled. Run git status first. If there are uncommitted changes, create a branch called my-local-work, commit them there, and tag that commit before-pull. If there are none, just tag the current commit before-pull.
- Then switch to main and run git pull, so my local copy matches GitHub. If the pull does not finish cleanly, stop and tell me.
- Point "after-pull": the version that was just pulled. Tag it after-pull.
- Point "cleanup": create a branch called cleanup from after-pull and do all the work on it. Commit after each step below, and make sure the app still builds at every commit.
- Points "good-1", "good-2", ...: every time I tell you a part is good and you merge it into main, tag main with the next good-N name.
- If I ask to see the points, list them all with one line about what each one contains.
- If I say I want to go back to a point (I may describe it in Arabic by its meaning), create a new branch from that point's tag and switch to it. Never delete, move or overwrite a point.
- If git asks you for a name or email before committing, ask me for them. Don't invent any.

WHAT YOU MAY DO WITH GITHUB
- When everything is done, stay on cleanup, push nothing, and tell me it is ready for me to test.
- If I say it is good, merge cleanup into main and push, and push all the tags with it.
- If I say it is bad, delete cleanup and switch back to main.
- If I say only some steps are good, merge up to the last good commit, tag it as explained above, and push.

WORKING ACROSS SESSIONS
- This task may be split across several sessions, possibly with different models. Nothing important may live only in your memory: everything must be in git commits or in the two files below.
- In the FIRST session only: copy this entire instruction text, word for word, into TASK_INSTRUCTIONS.md in the project root, and commit it on cleanup together with CLEANUP_NOTES.md in your first commit.
- Keep CLEANUP_NOTES.md in the project root with two parts:
  1. The flow: your notes from the images file, and the mapping table from step 1 (update it after I confirm it).
  2. Progress: what is done and committed, what is half-finished, what comes next, and any questions you have for me. Update it after every commit and before you stop.
- At the start of every session after the first: read TASK_INSTRUCTIONS.md first. Then run git status: if there are uncommitted changes, they are probably half-finished work from the previous session, so review them, finish or fix them, and commit. Never discard them. Then read CLEANUP_NOTES.md and git log, find the next unfinished step, and continue from exactly there. Never redo work that is already committed.
- The SAFE POINTS tags are created only once, in the first session. Later sessions must not create them again.
- If I tell you to stop and hand over (I may say it in Arabic): finish the small piece you are on, commit, update CLEANUP_NOTES.md, and stop with a one-line message about where you stopped.
- Don't delete TASK_INSTRUCTIONS.md or CLEANUP_NOTES.md unless I tell you to.

Do the following, in this order:

1. MATCH THE FLOW TO THE CODE
- Read every Dart file under lib/ and work out what each screen really is from its content, not from its name.
- Match every screen in the flow to the screen in the code that does the same job. The file may have a completely different name, may sit inside a bigger file, or may be one of several near-identical copies. I prefer reusing an existing screen over building a new one, so propose the existing one.
- Use the pictures from your notes to double-check every match: the layout and the labels should agree with what the code builds. If a match is uncertain, mark it with a question mark in the table instead of guessing.
- If a screen in the flow truly has no code that does its job, don't invent anything. List these screens separately and ask me, for each one, whether to build it later in this task or to leave it for the team.
- If a file is a screen that does not appear in the flow, list it separately too. Don't delete it.
- If anything in the flow is unclear, ask me.
- Send me one table that covers everything: every screen name as written in the flow, next to it the file and class that implement it, plus the duplicate copies, then the separate lists of screens with no code and of files not in the flow. Wait for my confirmation before you change any code.

2. REMOVE THE DUPLICATION
- If the same screen exists in more than one file, keep the most complete and cleanest version, carry over anything useful that only the other versions have, and delete the rest.
- Extract everything repeated into reusable widgets: not just whole screens, but also smaller pieces such as containers, cards, list items, app bars, buttons and text fields. Put shared widgets in one widgets/ folder and keep one screen per file.
- Move repeated colors, text styles and spacing into one shared theme/constants file instead of hard-coding them in each screen.
- Replace every copy with the shared widget and delete the old code. Then remove whatever became unused after that: files, classes, imports and dependencies.
- If I approved building any missing screen in step 1, build it now from the shared widgets, in the same style as the rest of the app.
- Don't change how the screens look or behave, and don't rewrite screens from scratch. Refactor the existing code.

3. CONNECT THE SCREENS
- Follow the flow exactly: every button, card or list item that leads to another screen in the flow must navigate to that screen.
- If I told you to leave a screen unbuilt, don't connect anything to it.
- Use only Flutter's plain built-in navigation: Navigator.push with MaterialPageRoute. No routing package (go_router, auto_route, get, etc.) and no named routes.

4. CHECK THE RESULT
- Run flutter analyze and fix the problems in the code you touched.
- Run the app and go through every arrow in the flow to confirm that each screen opens the correct one. If you can't run the app, say so clearly instead of assuming it works.

5. WRITE THE APP DOCUMENTATION
After everything above is done and the final structure is settled, write a file called APP_DOCUMENTATION.md inside the same "flow screen" folder, in English. Write it so that someone who has never seen this codebase can plan a Firebase integration without reading the code. Commit it on cleanup. It must contain, in this order:
1. PROJECT FACTS: app name, the package/applicationId for Android and the bundle id for iOS from the native config files, Flutter and Dart versions, and the full pubspec.yaml dependency list with versions.
2. FOLDER STRUCTURE: the final folder tree under lib/, with one line per folder explaining what lives there.
3. SCREENS: one section per screen: its name, its file path, what it does, what the user can do on it, what data it currently displays and where that data comes from right now (hard-coded list, local model, nothing), and where it navigates to and from.
4. SHARED WIDGETS: one section per widget in the widgets/ folder: its name, its file path, what it renders, and which screens use it.
5. MODELS: one section per model class: its file path, every field with its type, and where it is used.
6. FORMS AND INPUTS: every screen with user input: every field, its controller, its validation rules, and what happens when the user submits right now.
7. STATE AND SERVICES: how state is currently managed (setState or nothing else?), any local storage, and any service or helper class worth knowing about.
8. DATA THAT NEEDS A BACKEND: for each screen that displays or collects data, one line describing what real data it will need from Firebase (for example: a list of blood requests with donor name, blood type, city, and date).
9. GAPS AND TODOs: anything unfinished, mocked, or broken that you noticed, so it is not discovered later by surprise.
Be factual and concrete everywhere: real file paths, real class names, real field names. If something is unclear in the code, describe what you see instead of guessing. From now on, in any later task, whenever you change the code, update APP_DOCUMENTATION.md with the change in the same task.

RULES FOR THE WHOLE TASK
- Don't add Firebase or any state management package now. We will add Firebase later and keep modifying the app, so just keep the code organized in a clear folder structure, so that this can be done without rewriting the screens.

FINAL REPORT
Summarize: the final mapping between the flow and the files, the shared widgets you created and where they are, everything you deleted, the commits you made on cleanup (one line each, so I can choose the last good one), the buttons that lead to a screen left unbuilt, the safe points you created, and anything you weren't sure about.
