<div align="center">
  <img src="Resources/SproutDiaryIcon.png" width="108" alt="Sprout Diary’s hand-drawn peach notebook icon">

  <h1>Sprout Diary · 小芽日记</h1>

  <p><strong>A little space for your everyday life.</strong><br>
  Write, notice how you feel, and revisit the days you’ve kept.<br>
  A free, open-source Mac diary that works offline.</p>

  <p><a href="#build-and-run"><strong>Build for Mac</strong></a> · <a href="#unlock-with-your-diary-password">Password lock</a> · <a href="#简体中文">简体中文</a> · <a href="LICENSE">MIT License</a></p>

  <img src="docs/diary-workspace.png" width="900" alt="Sprout Diary writing workspace with a calendar, entry list, mood picker, tags, and a sample diary entry">
</div>

## Unlock with your diary password

Set a password the first time you open Sprout Diary. Each time you reopen the app or return to a locked diary, enter that password to see your entries. You can lock it anytime with <kbd>⇧</kbd><kbd>⌘</kbd><kbd>L</kbd>. It also locks after about five minutes of inactivity, on sleep, and when the Mac screen locks.

<p align="center"><img src="docs/diary-password.png" width="700" alt="Sprout Diary’s locked screen with a diary password field and an Unlock Diary button"></p>

## Write the day as it felt

Give an entry a date, pick one of five hand-drawn moods, and add tags if you like. The diary saves as you write. A little green sprout marks each date with an entry.

<p align="center"><img src="docs/calendar-and-moods.png" width="700" alt="A close-up of the hand-drawn calendar with a sprout marking a journal day, beside the five illustrated moods"></p>

## Find a moment again

Search titles, text, tags, or moods, or select a date or tag to narrow down the list. Export a single entry or your whole diary as Markdown whenever you want a portable copy.

<p align="center"><img src="docs/diary-search.png" width="850" alt="Sprout Diary search showing one matching sample entry about a rainy day, opened in the writing pane"></p>

<sub>These screenshots use a sample diary. The app interface is currently in Simplified Chinese.</sub>

## Build and run

You’ll need macOS 14 or later and Xcode with its macOS SDK selected. The build uses the SwiftUI and system frameworks that ship with macOS.

```sh
git clone https://github.com/janehwzn/sprout-diary.git
cd sprout-diary
./Scripts/build.sh
open "build/Sprout Diary.app"
```

Drag the built app to Applications to keep it handy. On first launch, choose a diary password and press <kbd>⌘</kbd><kbd>N</kbd> to write your first entry.

## Privacy and password

The app works offline, without an account. Entries, moods, dates, and tags are stored together in an encrypted local vault at `~/Library/Application Support/Quietleaf/journal.vault`. The folder name comes from an earlier version of the app.

The vault uses AES-GCM with a password-derived key. Keep your password somewhere safe. The app has no password recovery. Markdown exports are readable plaintext files.

## 简体中文

**小芽日记**是免费的开源 Mac 日记。可以记录心情、按日历和标签翻看日记、搜索正文，也可以把单篇或全部日记导出为 Markdown。

用上面的命令编译并打开应用。首次打开时设置日记密码，按 <kbd>⌘</kbd><kbd>N</kbd> 开始写。日记库加密保存在本机，忘记密码后无法恢复。导出的 Markdown 是明文。

## License

[MIT](LICENSE)
