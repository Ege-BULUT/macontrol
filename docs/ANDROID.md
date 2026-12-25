# macontrol on Android

The Android app has the Mac app's sections, made for a phone: Overview, Disk Map with Sunburst, Treemap and Cosmos and the flights between folders, Clean, Uninstall, Debloat, History and Agent. It is written in Kotlin with Jetpack Compose, because Swift has no way to draw Android's own controls. The code is in [`android/`](../android).

It needs Android 11 or later.

## Install

Download `macontrol-android-<version>.apk` from the [releases](https://github.com/Ege-BULUT/macontrol/releases) and open it on the phone. Android can lock "Usage access" for apps that come from outside a store: the switch is then grey and says "Controlled by Restricted Setting". Tap macontrol's name above it, then ⋮, then "Allow restricted settings".

## What works

| | macOS | Android |
|---|---|---|
| Disk Map: Sunburst, Treemap, Cosmos, flights, removal scenes, Discard Pile | Yes | Yes, for your files and memory cards. Android closes each app's private storage to every other app |
| Clean | Caches, logs, build data | Thumbnails, app installers, unfinished downloads, messaging media, logs, folders of removed apps. Caches inside apps go all at once, through Android's own dialog |
| Duplicates | Your home folder or any folder | Your files, of 100 KB and more. Hidden files, folders with a Git repository, and apps' caches and databases are left out |
| Uninstall | With leftovers | With leftovers. Android asks once more |
| Debloat | Removes Apple's optional apps | Android lets no app remove what came with the phone. macontrol opens the page where you can disable it, and shows the `adb` command that removes it for you |
| Startup | A switch for each item | A list of the apps that start with the phone. Android lets no app switch that, so macontrol opens the page where you can |
| Memory | What each program holds, and a way to quit apps | How much is available, and the apps you opened in the last day. Android tells no app what another one holds, and since Android 14 lets none close another; Force stop on Android's page does |
| History and undo, hardcore mode | Yes | Yes |
| Agents | `mctl` and MCP | Over a USB cable, with `adb` |
| Administrator removals, restore points, rules file, terminal | Yes | No |

## macontrol's Trash

Android has no Trash that every app shares. macontrol keeps its own: a folder named `macontrol Trash` at the top of the storage the item was on. Moving there is a rename, so it takes no time and no space, and Undo puts the item back where it was with its date. The space comes back when you empty it in History.

If you uninstall macontrol, the folder and what is in it stay. Any file manager can open it.

## Copies

Duplicates compares files byte for byte, never by name. One file of a group always stays: the last one can't be ticked. Right before a copy moves, macontrol compares it once more with the one that stays, and leaves it where it is when they differ, when the other one is gone, or when it is in the Trash.

Of several copies, macontrol suggests keeping one that the phone rings with (`Alarms`, `Ringtones`, `Notifications`), then one in the gallery or in Documents, then the older one.

Some apps look for a file in their own folder: a chat shows a photo from there, a game or a music player its own data. If that is the copy you remove, the app can no longer find it.

## Apps that start with the phone

Tried on an emulator with Android 16, with two small test apps:

- After **Force stop** on Android's page for the app, it did not start with the phone. That holds until you open the app again.
- With its **background usage turned off**, it still started there. Another version of Android, or another phone, may hold it back.

macontrol says which of the two an app is in. Some phone makers hold apps back on their own as well; macontrol can't see that. Messages and reminders from such an app may come late, or only when you open it.

## What it never moves

- The folders Android makes itself (`DCIM`, `Download`, `Documents`, `Music` and the others) and `Android` with its `data`, `media` and `obb`. What is inside `DCIM`, `Download` and the rest can go; the folders stay.
- Anything reached through a link, and anything outside your storage.
- A file that changed since the scan. A folder that got something new since then can still go to the Trash, where nothing in it is lost, but hardcore mode refuses it.
- In Clean, thumbnails and caches where anything changed in the last 10 minutes, and downloads that changed in the last day. It looks once more right before the move.

These hold for you, for an agent's plan and in hardcore mode. All of it is in [`safety/`](../android/app/src/main/java/dev/macontrol/safety), the only code in the app that moves or deletes files, and `SinkTest` fails when another file does.

## Permissions

| Permission | Why | Without it |
|---|---|---|
| All files access | To see and move your files | Nothing works; the app asks for it on its first page |
| Usage access | Sizes of apps and when you last used them | Uninstall shows names without sizes |
| Internet, ask to install apps | The daily look for a new version, and handing it to Android | |
| See installed apps, ask to uninstall | Uninstall, Debloat, and knowing which folders belong to a removed app | |

Nothing the app reads leaves the phone. When you open it, and once a day while it stays open, it asks GitHub for the public list of its releases, and the request says nothing about you or the phone. Only `Updates.kt` uses the network, and a test keeps it that way. A new version is downloaded when you press Update; Android compares its signature with the installed app's and asks you before it installs. The switch is at the foot of the Overview.

## Agents

An agent on your computer can look and propose; only a button on the phone moves anything. Turn on USB debugging, connect the phone, and give the agent this:

```sh
adb shell content read --uri content://dev.macontrol.agent/help
```

It lists the rest: `status`, `scan`, `clean`, `apps`, and `plan`, which the agent writes and reads. A plan shows on the phone with a reason for each item. Items that macontrol's catalog calls Safe are ticked; the others wait for you, whatever the agent says. What Clean leaves alone, because it is in use or belongs to another app such as WhatsApp, can't be ticked at all. The agent then reads what you decided.

The door opens for `adb` only. Other apps on the phone are refused, by a permission and by a check of who is asking.

## Build from source

You need JDK 17 or later and the Android SDK (platform 36).

```sh
cd android
./gradlew :app:testDebugUnitTest     # the tests; no phone needed
./gradlew :app:assembleDebug         # app/build/outputs/apk/debug/app-debug.apk
adb install -r app/build/outputs/apk/debug/app-debug.apk
```

The only libraries are Android's own: Jetpack Compose with Material 3. Tests also use JUnit and `org.json`.

## How it is tested

The tests move, delete and restore real files in temporary folders: protected places and other spellings of their names, links, files that changed, undo onto a name that is taken, a damaged journal, undo and Empty Trash at the same moment, folders that changed before a permanent deletion. Cosmos has a test on both sides: `CosmosTest` (Kotlin) and `CosmosAndroidTests` (Swift) compare against the same stored pixels, so the two apps draw the same places. For the removal scenes they compare the mean colour of every 8 by 8 pixels at eight moments, for folders, single files and several files at every scale. After a change to the painter or a scene, run the Swift test with `MACONTROL_WRITE_COSMOS=1` to store new ones.

By hand it has run on an emulator only (Android 16): all sections, undo, uninstall, a memory card put in and taken out, a storage filled to the last byte, light and dark, large text, and a phone held sideways. It has not run on a real phone yet.

A storage with 50,000 files scans in about 5 seconds on that emulator.
