# Rafiq

Rafiq is a personal voice assistant for an iPhone X running iOS 16. It runs on the phone. You build it on GitHub's free Mac, then install the file with Sideloadly and a free Apple ID. You do not need a Mac, a paid Apple Developer account, or a paid Google plan.

You talk or type. Rafiq answers with Google Gemini, can speak the answer, and can use your calendar, reminders, contacts, location, and notes that stay on the phone. It asks you before it creates, changes, or deletes anything.

The app you install already contains every feature. Try them in the order below so it does not all arrive at once.

## Plan

1. Get an empty screen onto the iPhone, with no key and no account charges.
2. Save a free Gemini key on the phone.
3. Send a typed message.
4. Use the microphone and spoken replies, in English or Arabic.
5. Save a note inside Rafiq.
6. Read and add a calendar event.
7. Read and add a reminder.
8. Search a contact.
9. Ask where you are.

Each of those is a section below with every click.

## What you need

- A Windows PC
- Your iPhone X, unlocked, with a passcode
- A Lightning cable
- A free Apple ID. A spare one is safer than the Apple ID you use for purchases.
- A free Google account, for the Gemini key
- A public GitHub repository. A private repository can spend paid macOS minutes. This project never asks you to pay.

You do not need Xcode. You do not need a $99 Apple Developer membership.

Never put your Gemini key, Apple ID, or password in this project. The key is typed only into the app, which stores it in the iPhone Keychain.

## 1. Put the project on GitHub

This project is not a public GitHub repository until you create one.

1. In this chat, click the **Create repo** pill.
2. Create a **public** GitHub repository.
3. Do not add a license file if GitHub offers one. This project already has its files.
4. Do not type an API key anywhere on GitHub.

If the repository was created as private:

1. Open the repository on github.com.
2. Click **Settings**.
3. Click **General**.
4. Scroll to **Danger Zone**.
5. Click **Change repository visibility**.
6. Choose **Public** and confirm.

## 2. Let GitHub build the app

GitHub builds the unsigned app on a Mac. That is the only Mac in the process.

1. Open the repository on github.com.
2. Click **Actions**.
3. If GitHub says workflows are disabled, click **I understand my workflows, go ahead and enable them**.
4. Click **Build unsigned iPhone app** in the left sidebar.
5. If a run is already going, click it. If nothing is running, click **Run workflow**, then click the green **Run workflow** button.
6. Wait until the yellow dot turns into a green check. The first build can take several minutes.
7. If it is a red X, open the run, open the failed step, and read the last lines. The usual fixes are in the last section of this file.

## 3. Download the app file

1. On the green run, scroll to **Artifacts**.
2. Click **Rafiq-unsigned-ipa**. A zip file downloads.
3. Open your Downloads folder.
4. Right-click the zip and click **Extract All**, then **Extract**.
5. Inside the new folder, find `Rafiq-unsigned.ipa`.
6. Do not unzip the `.ipa`. Sideloadly needs the `.ipa` itself.

GitHub keeps that file for 14 days. To make a new one, repeat step 2 from **Run workflow**.

## 4. Install Apple's Windows software

Sideloadly talks to the iPhone through iTunes and iCloud. The Microsoft Store versions do not work.

1. Open **Settings**, then **Apps**, then **Installed apps**.
2. Search for **iTunes** and **iCloud**.
3. If one says Microsoft Store, uninstall it.
4. Open [Apple's 64-bit iTunes download](https://www.apple.com/itunes/download/win64) and install it. Click **Yes** if Windows asks.
5. Open [Apple's iCloud for Windows page](https://support.apple.com/en-us/103226) and install iCloud from that Apple page, not from the Store.
6. Restart Windows.
7. You do not need to sign in to iTunes or iCloud.

## 5. Install Sideloadly

1. Open [sideloadly.io](https://sideloadly.io).
2. Download the Windows installer. Do not download Sideloadly from any other site.
3. Open `SideloadlySetup64.exe` from Downloads.
4. If Windows says **Windows protected your PC**, click **More info**, then **Run anyway**.
5. Click **Next** until the installer finishes.
6. Open **Sideloadly** from the Start menu.

## 6. Install Rafiq on the iPhone

1. Unlock the iPhone and leave it unlocked.
2. Plug in the Lightning cable.
3. If the iPhone asks **Trust This Computer?**, tap **Trust**, then enter the passcode.
4. Sideloadly should show the iPhone's name. If the list stays empty, open iTunes once with the phone plugged in, tap Trust on the phone, then go back to Sideloadly.
5. Drag `Rafiq-unsigned.ipa` onto the IPA icon in Sideloadly, or click the icon and choose that file.
6. Sideloadly should show the name Rafiq. It is normal that the file was unsigned. Sideloadly signs it.
7. Click the Apple ID box and type the email address of your free Apple ID.
8. If you see a switch with round arrows beside **Start**, leave it on. That is the 7-day refresh.
9. Click **Start**.
10. Type the Apple ID password when Sideloadly asks. It is sent to Apple so Apple can sign the app. Sideloadly is not an Apple product. A spare Apple ID limits the damage if you are unsure.
11. If Apple sends a six-digit code to your other devices or by text, type that code into the window Sideloadly opens.
12. Wait until Sideloadly says the install finished. The Rafiq icon appears on the Home Screen.

If Sideloadly says the bundle id is not available:

1. Click **Advanced Options**.
2. Change the bundle id to something only you would use, such as `app.rafiq.voice.yourname`.
3. Use letters, numbers, and dots. Do not use spaces.
4. Click **Start** again.

A free Apple ID can hold about 3 sideloaded apps at once, and the app stops opening after 7 days until Sideloadly signs it again. Your notes and key stay if you do not delete the app.

## 7. Turn on Developer Mode and trust the app

iOS 16 will not open a sideloaded app until you do both of these.

Developer Mode:

1. On the iPhone, open **Settings**.
2. Tap **Privacy & Security**.
3. Scroll to the bottom.
4. Tap **Developer Mode**.
5. Turn it on.
6. Tap **Restart**.
7. When the phone is back, tap **Turn On**.
8. Enter your passcode.

If Developer Mode is missing, the install in step 6 has to finish first. Then swipe up from the bottom of the screen, flick Settings away, open Settings again, and look at the bottom of **Privacy & Security**.

Trust the app:

1. Open **Settings**.
2. Tap **General**.
3. Tap **VPN & Device Management**.
4. Under **Developer App**, tap your Apple ID email.
5. Tap **Trust**.
6. Tap **Trust** again.

Open **Rafiq**. You should see a warm screen that says Rafiq is ready, a gear at the top, a round microphone button, and a place to type. You do not need a key yet. Nothing on this screen contacts Google.

## 8. Get a free Gemini key and save it

Do this on the iPhone if you can. A computer works too, as long as you can copy the key onto the phone. Do not paste the key into GitHub, email it to a stranger, or put it in a file in this project.

1. Open Safari.
2. Go to [aistudio.google.com/apikey](https://aistudio.google.com/apikey).
3. Sign in with a free Google account.
4. Tap **Create API key**.
5. If it asks for a project, create a key in a new project. Do not add a credit card.
6. Copy the key.
7. Open Rafiq.
8. Tap the gear at the top right.
9. Tap the API key field.
10. Paste the key.
11. Tap **Save API key**.
12. You should see **The key is saved on this iPhone.**
13. Tap **Done**.

The copper banner at the top of the chat should disappear.

In Settings, the model name is `gemini-3.8-flash`. It is saved as you type. Change it only if Google AI Studio shows a different name you want to try. Tap **Reset model name** to put the default back. Letters, numbers, dots, dashes, and underscores only.

**Speak replies** is on. Rafiq will read answers out loud. Turn it off there if you want silence. That change happens immediately.

## 9. Send a chat

1. Tap the message field.
2. Type `Hello`.
3. Tap **Send**.
4. Wait for **Thinking…**. The first answer can take a few seconds.
5. Read the reply. If **Speak replies** is on, you should hear it too.

The phone needs Wi-Fi or cellular data for this. Notes, the key, and the chat stay on the phone, but the message you send goes to Google.

## 10. Use the microphone

The first tap asks for permission. Rafiq does not ask on launch.

1. Tap the round microphone button.
2. When iOS asks about Speech Recognition, tap **Allow** or **OK**.
3. When it asks about the Microphone, tap **Allow** or **OK**.
4. Speak a short sentence, for example `What can you help me with?`
5. Watch the words appear.
6. Tap the round button again. That sends what you said.
7. If the words are wrong, ignore them and type the message instead.

Apple may process the audio to turn it into text. You can still type if you say no to the microphone.

If you said no earlier and want to allow it:

1. Open **Settings** on the iPhone, not the gear inside Rafiq.
2. Tap **Privacy & Security**.
3. Tap **Speech Recognition**, then turn on Rafiq.
4. Go back, tap **Microphone**, then turn on Rafiq.

## 11. Save a note

Notes live inside Rafiq. They are not the Apple Notes app.

1. Type `Make a note called Shopping with milk and bread.`
2. Tap **Send**.
3. A card asks you to confirm the exact note. Read it.
4. Tap **Confirm**, or say `yes` into the microphone and tap the microphone again.
5. The chat should say the note was saved. If you tap **Cancel** or say `no`, nothing is saved.
6. Type `What notes do I have?` and tap **Send**.
7. Rafiq should mention Shopping.

Saying a new sentence while the card is up, other than yes or no, does not confirm it. Tap **Confirm** or **Cancel** first.

## 12. Use the calendar

The first calendar question asks for permission. Later questions do not, unless you said no.

1. Type `What's on my calendar tomorrow?`
2. Tap **Send**.
3. When iOS asks about Calendars, tap **Allow** or **OK**.
4. Rafiq should answer from the Calendar app. An empty calendar is a valid answer.

To add something:

1. Type `Add a calendar event tomorrow at 3 pm called Dentist, until 4 pm.`
2. Read the confirmation card. It should name Dentist and the time.
3. Tap **Confirm** only if that is what you want.
4. Open the Calendar app and check that Dentist is there.

If it says there is no calendar, open the Calendar app, tap **Calendars**, and turn on or add one. Then ask again.

To change or delete it, ask in a sentence, read the card, and confirm. Rafiq will not change the calendar just because the model suggested it.

## 13. Use reminders

1. Type `What reminders do I have?`
2. Allow Reminders when iOS asks.
3. Type `Remind me tomorrow at 9 am to take the keys.`
4. Read the card. Confirming a time also sets an alert.
5. Tap **Confirm**.
6. Open the Reminders app and check the item.

If it says there is no reminder list, open Reminders, create a list, and ask again.

## 14. Search contacts

1. Type `What is the phone number for` and then a name that is already in Contacts.
2. Allow Contacts when iOS asks.
3. Rafiq should answer with the matching number.

Only the matches for that search are sent to Google, not your whole address book. Skip this if you do not want a name and number sent to Google.

## 15. Ask where you are

1. Type `Where am I?`
2. Allow Location when iOS asks, and choose **Allow While Using App** if you see that choice.
3. Rafiq should name the place or give a location.

This uses the location only for that answer. The place is sent to Google so it can answer. Rafiq does not track you in the background.

If it cannot find you, stand near a window and ask again.

## 16. Switch to Arabic

1. Tap the gear.
2. Tap **العربية** in the language control.
3. The screen should switch to Arabic and lay out from right to left. You do not tap Save for this.
4. Tap **تم**.
5. Type `ما هي ملاحظاتي؟` or tap the microphone and speak Arabic.
6. Tap the microphone again to send.

The iPhone's own language still controls Apple's permission popups. Rafiq's language controls the app, the voice, and the replies.

If Settings says the iPhone has no Arabic voice:

1. Open the iPhone **Settings** app.
2. Tap **Accessibility**.
3. Tap **Spoken Content**.
4. Tap **Voices**.
5. Tap **Arabic**.
6. Download a voice.
7. Come back to Rafiq.

To return to English, open the gear and tap **English**.

## When the free limit is reached

Gemini's free plan has limits per minute and per day. The daily limit resets at midnight Pacific time.

If you hit it, Rafiq says that Google's free limit for this model has been reached, and it shows Google's own message underneath. Wait and try again, or:

1. Tap the gear.
2. Replace the model name with another name shown in Google AI Studio.
3. The name is saved as you type.
4. Tap **Done** and try again.

If the message says Google wants a paid plan or a credit card, do not add one unless you have decided to pay Google yourself. Rafiq never charges you. Create a new free key in a new AI Studio project, or try a different free Google account, then paste the new key in Settings.

A wrong key says Google rejected it. A wrong model name says Google does not have that model.

## After 7 days

A free Apple ID signature expires. The icon can remain, but opening Rafiq shows an unverified-app message.

1. Plug in the iPhone and unlock it.
2. Open Sideloadly.
3. Choose the same `Rafiq-unsigned.ipa` and the same Apple ID.
4. Click **Start**.
5. Do not delete Rafiq first. Deleting it removes the saved key, the chat, and the notes.

If the round-arrow refresh is on, and the iPhone is reachable, Sideloadly can sign it again before the week ends. The first install still needs the cable.

## If the GitHub build fails

1. Open the red run.
2. Click the failed step.
3. Read the bottom of the log.

Then check:

- The repository is public.
- The workflow file `.github/workflows/build-ipa.yml` is on the branch GitHub built.
- You did not edit the project to add a paid capability, a signing team, or a secret.

Use **Run workflow** again after a fix. You do not need a Mac to do that.

## What Rafiq will not do

- It does not answer to "Hey Siri". A free Apple ID cannot install that kind of extension. Tap the microphone inside Rafiq.
- It does not use push notifications, iCloud, App Groups, or any capability that requires a paid developer account.
- It does not send your key, your notes file, or your whole contacts list anywhere by itself.
- It does not create, change, or delete a calendar event, reminder, or note until you tap **Confirm** or answer yes.

## Where the pieces are

| File | What it is |
| --- | --- |
| `project.yml` | The XcodeGen description. GitHub turns this into an Xcode project. |
| `.github/workflows/build-ipa.yml` | The Mac build that uploads `Rafiq-unsigned.ipa`. |
| `Rafiq/ChatScreen.swift` | The chat, microphone button, and confirmation card. |
| `Rafiq/SettingsScreen.swift` | Language, voice, model name, and API key. |
| `Rafiq/KeychainStore.swift` | Saves the key in the Keychain. |
| `Rafiq/GeminiClient.swift` | Calls Gemini and keeps function-call signatures intact. |
| `Rafiq/SpeechListener.swift` | Speech to text. |
| `Rafiq/SpeechSpeaker.swift` | Spoken replies. |
| `Rafiq/NotesStore.swift` | Notes saved on the iPhone. |
| `Rafiq/CalendarTool.swift` | Calendar. |
| `Rafiq/RemindersTool.swift` | Reminders. |
| `Rafiq/ContactsTool.swift` | Contact search. |
| `Rafiq/LocationTool.swift` | Current location. |
| `Rafiq/Info.plist` | The permission sentences iOS shows. |

Permission text is also in `Rafiq/en.lproj/InfoPlist.strings` and `Rafiq/ar.lproj/InfoPlist.strings`.
