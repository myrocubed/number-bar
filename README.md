# Number Bar

An iPhone keyboard with a 1-0 row that is always visible, on the letters page and both symbol pages.

![The three pages, drawn from the layout code](docs/layout.png)

## Build

The **Build IPA** workflow runs on every push to `main` and uploads `NumberBar-unsigned-ipa`. On a Mac with Xcode and XcodeGen, run `bash scripts/build-ipa.sh`.

`swift test` runs the tests for the typing logic.

## Install

1. Unzip the download from GitHub and open `NumberBar-unsigned.ipa` in SideStore.
2. If SideStore asks about app extensions, keep them. The keyboard is the extension, so removing it leaves only the setup app.
3. Open Number Bar, tap **Open Settings**, then **Keyboards**, and switch on Number Bar. It's also under Settings > General > Keyboard > Keyboards > Add New Keyboard.
4. In any text field, hold the globe key and pick Number Bar.

## Limits

- English QWERTY only. No autocorrect, suggestions, swipe typing, emoji page or accented letters.
- No key sounds or vibration.
- iOS uses its own keyboard for passwords, and some apps block other keyboards.

It doesn't ask for Full Access, so it has no network access, and it doesn't save what you type.

## Code

- `Core`: layout and typing rules, no iOS code
- `Keyboard`: the keyboard extension
- `App`: the setup screen
