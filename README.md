# LEJ Skydive Speak

You’re lying on the floor with your head inside a 3D printer. Your left hand is holding a belt under tension. Your right hand is holding an Allen key. Your mouth is holding the only two screws in the house that fit this particular bracket.

You take the screws out of your mouth long enough to ask Skydive, “Okay, what do I do next?”

Skydive writes you a beautiful, detailed answer on a screen you can’t see.

**I made a Mac app for the eleven of us.**

Skydive Speak gives Skydive a little text box and a Speak button in your Mac’s menu bar. Your Mac reads the next step out loud. You can keep both hands on the printer.

## Give Skydive a voice

Open Skydive Speak and tell Skydive something like this:

> I can’t see the screen. For each reply, open the blue waveform in the Mac menu bar, click the message field, press Command-A, type one short step, and press Return. Wait for me to say “next” before giving me another step.

Skydive needs to be able to use your pointer and keyboard. This app handles speech output only. Keep using your usual way of talking to Skydive. You can also type or paste a message yourself.

- Click the **blue waveform** to show or hide the controls. Right-click it to quit.
- Press **Return** or click **Speak** to read the message aloud. **Stop** interrupts playback.
- Choose an installed voice from the dropdown. The app remembers your choice.
- Expand **History** to read earlier messages, newest first. Quitting clears the history.

## Build and open

You need a Mac with Xcode or Apple’s Command Line Tools, including Swift. The app uses AppKit and the built-in `/usr/bin/say` command. There are no third-party packages or API keys.

Run these commands in Terminal:

```sh
git clone https://github.com/justfinethanku/LEJ-Skydive-Speak.git
cd LEJ-Skydive-Speak
./build.sh
open "build/Skydive Speak.app"
```

To reopen it later, double-click **Skydive Speak.app** in the **build** folder. You can also drag it to Applications. Look for the waveform in the menu bar. The app has no Dock icon.

## If macOS complains about signing

The script compiles the app on your Mac, gives it a local ad hoc signature and verifies it. You don’t need a paid developer account to build it. This project doesn’t ship a Developer ID–signed, Apple-notarized download. A copy built on someone else’s Mac may trigger a [Gatekeeper warning](https://support.apple.com/en-us/102445). Build from source on your own Mac and leave Gatekeeper enabled.

**“Resource fork, Finder information, or similar detritus not allowed”** is an error we actually hit. Finder or a sync service can attach extra metadata to the app. The script signs a fresh build in a temporary folder before copying it back. If the error returns, try a fresh clone in a local folder outside any synced directory and run `./build.sh` there. See [Apple’s explanation of the metadata error](https://developer.apple.com/library/archive/qa/qa1940/_index.html).

If you’re still stuck, you may need your own ChatGPT app to help fix things on your Mac. Paste the exact error after removing private details, along with this prompt:

> I’m building LEJ Skydive Speak on macOS. Please review build.sh and help me figure out whether my Swift tools, file metadata or local signature caused this error. Walk me through the smallest fix. Keep Gatekeeper on and limit changes to this project.

## Privacy

Speech runs locally. The app keeps history in memory and saves your voice preference. While a message is playing, its text can appear in the arguments of the local `say` process. Avoid speaking passwords or other secrets.

## Check your build

Quit any running copy first. In a logged-in Mac desktop session, run `"build/Skydive Speak.app/Contents/MacOS/SkydiveSpeak" --test-menu`. It checks the blue icon and toggles the panel twice, then exits. For a speech check, reopen the app, pick a voice, type “Where did I put those screws?” and press Return. Expand History to check the entry.

## License

[MIT](LICENSE) © 2026 Jonathan Edwards
