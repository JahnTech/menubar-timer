# Menubar Timer

A countdown timer for the macOS menu bar. When the time is up, a window appears
above all other apps and a sound plays until you react.

<img src="docs/images/panel.png" width="326" alt="The panel of Menubar Timer: fields for duration and label, presets, a running timer with 33:21 left">

- Several timers at once, each with an optional name
- The menu bar shows the remaining time of the timer that ends next
- Pause, resume, repeat, or add 5 minutes
- The alert also appears over full-screen apps and while a Focus is on
- Timers survive quitting the app and restarting the Mac
- No network access, no tracking, no third-party code

## Install

You need a Mac with Apple silicon and macOS 27 or later.

1. Download the DMG from the
   [latest release](https://github.com/JahnTech/menubar-timer/releases/latest).
2. Open it and drag **Menubar Timer** to **Applications**.
3. Open the app from **Applications**. macOS blocks it at first:
   [allow the app to open](#allow-the-app-to-open).

An hourglass appears in the menu bar. There is no Dock icon.

The release also offers the app as a ZIP. Move the unpacked app to
**Applications** before you open it for the first time: the first launch adds it
to your login items from where it is. You can switch this off in its settings.

If you do not want to trust a ready-made app, you can
[build it yourself](#build-it-yourself).

**Update:** the app does not look for new versions. Quit it, download the new
release and replace the app in **Applications**. Your timers and settings stay.
macOS blocks every new version once: [allow it](#allow-the-app-to-open) again.

**Remove:** switch off **Launch at login** in the settings, quit the app and
move it to the Trash.

### Allow the app to open

macOS blocks the app, because it is not registered with Apple yet. You have to
allow it once after every installation and every update.

1. Open **Menubar Timer** from **Applications**. This warning appears. Click
   **Done**, not the blue button, which would delete the app.

   <img src="docs/images/warning.png" width="290" alt="Warning: “Menubar Timer” Not Opened, with the buttons Move to Trash and Done">

2. Click the Apple logo in the top left corner of the screen and choose
   **System Settings**.
3. Click **Privacy & Security** on the left and scroll down to **Security**.
   Next to the message about Menubar Timer, click **Open Anyway**.

   <img src="docs/images/open-anyway.png" width="481" alt="The section Security: “Menubar Timer” was blocked to protect your Mac, with the button Open Anyway">

4. macOS asks once more. Click **Open Anyway**, again not the blue button. If
   macOS asks for it, enter the password that you use to log in to your Mac.

   <img src="docs/images/confirm.png" width="290" alt="Question: Open “Menubar Timer”? with the buttons Move to Trash, Open Anyway and Done">

**There is no message about Menubar Timer?** macOS shows it only for about an
hour. Open the app again and click **Done**, then the message is back.

### Homebrew

If you use [Homebrew](https://brew.sh), it can do the download and the updates.
You still have to [allow the app to open](#allow-the-app-to-open), also after an
update.

```sh
brew install --cask jahntech/tap/menubar-timer
brew upgrade --cask menubar-timer
brew uninstall --cask menubar-timer
```

Add `--zap` to the last command to delete your timers and settings as well.

## Use

Click the hourglass, type a duration and press Return, or click a preset. The
menu bar then shows the remaining time:

<img src="docs/images/menu-bar.png" width="142" alt="Hourglass in the menu bar, next to it 32:57">

| You type     | Duration              |
| ------------ | --------------------- |
| `25`         | 25 minutes            |
| `90s`        | 90 seconds            |
| `1h30`       | 1 hour 30 minutes     |
| `1h 15m 10s` | 1:15:10               |

The units are `h`, `m` and `s` in every language. The limit is just under 100
hours.

**When the time is up,** the window stays until you choose **Dismiss**,
**Repeat** or **+5 Minutes**. The sound stops by itself after one minute. It
follows the system volume, so a muted Mac stays silent.

**Sleep:** a running timer keeps the Mac from going to sleep by itself, but not
when you close the lid. If a timer ends during sleep or while the app is closed,
the alert appears on wake or at the next launch and says when the timer ended.

**Settings:** edit the presets and switch launch at login on or off.

<img src="docs/images/settings.png" width="440" alt="The settings: a switch for launch at login and the list of presets">

If the hourglass is missing, the menu bar may be full. On a MacBook with a
notch, macOS hides items that do not fit.

## Languages

The app follows the system language and falls back to English.

No native speaker has reviewed these translations yet: Spanish, French, Italian,
Japanese, Simplified Chinese, Korean, Dutch, Polish, Brazilian Portuguese,
Turkish, Czech and Hungarian. English and German are reviewed. Corrections are
welcome; all texts are in `MenubarTimer/Localizable.xcstrings`.

## Build it yourself

You need Xcode 27 or later.

1. If Xcode is new or was just updated, open it once and let it install its
   additional components. Otherwise the build can fail with a plug-in error.
   In the terminal, `sudo xcodebuild -runFirstLaunch` does the same.
2. Build the app in the project folder:

   ```sh
   xcodebuild build -project MenubarTimer.xcodeproj -scheme MenubarTimer \
     -configuration Release -destination 'platform=macOS' \
     -derivedDataPath build/release
   ```

3. Quit Menubar Timer if it is running.
4. Open the result in Finder and drag **Menubar Timer** to **Applications**:

   ```sh
   open build/release/Build/Products/Release
   ```

5. Open it from **Applications**.

## Development

Open `MenubarTimer.xcodeproj` in Xcode. **⌘R** runs the app, **⌘U** runs the
tests. In the terminal:

```sh
xcodebuild test -project MenubarTimer.xcodeproj -scheme MenubarTimer \
  -destination 'platform=macOS' -derivedDataPath build
```

- A build from Xcode shares timers and settings with the installed app, so run
  only one of them at a time. It does not add itself to the login items.
- Without further setup, the app is signed for your own Mac only.
  `Config/Base.xcconfig` explains how to use your own certificate.

| Folder                  | Content                                           |
| ----------------------- | ------------------------------------------------- |
| `MenubarTimer/Timers`   | Timer logic without any interface                 |
| `MenubarTimer/Presets`  | The saved presets                                 |
| `MenubarTimer/Views`    | Menu bar panel and settings                       |
| `MenubarTimer/Alert`    | Alert window and sound                            |
| `MenubarTimer/System`   | Sleep and launch at login                         |
| `MenubarTimerTests`     | Automated tests                                   |

Bug reports and suggestions are welcome as GitHub issues. This repository
receives its changes from an internal one, so accepted pull requests are applied
there and appear here with the next update.

## License

[MIT](LICENSE), © 2026 JahnTech GmbH
