<div align="center">
  <img src="Resources/SproutDiaryIcon.png" width="132" alt="A hand-drawn peach diary with a smiling face and two little leaves">

  <h1>Sprout Diary · 小芽日记</h1>

  <p><strong>A private journal for the little things.</strong><br>
  A native macOS diary with hand-drawn moods, a sprout-filled calendar, and a password lock.</p>

  <p><a href="#build-and-run">Build for Mac</a> · <a href="#privacy-and-password">Privacy</a> · <a href="#简体中文">简体中文</a> · <a href="LICENSE">MIT License</a></p>

  <img src="docs/calendar-and-moods.png" width="760" alt="Sprout Diary’s paper calendar and five hand-drawn mood faces">
</div>

## Make a little space to write

- **Journal and mood** — Write an entry, choose a mood, and let your Mac save it as you go.
- **Calendar** — A little sprout marks each day with an entry. Select a day to revisit it.
- **Tags and search** — Filter by tag or date. Search titles, entries, tags, and mood names.
- **Markdown export** — Take a single entry or your entire journal with you.
- **Password lock** — Lock at any time with <kbd>⇧</kbd><kbd>⌘</kbd><kbd>L</kbd>. The app also locks after five minutes of inactivity, on sleep, and when the screen locks.

## Build and run

You’ll need macOS 14 or later and Xcode with its macOS SDK selected. The build uses the SwiftUI and system frameworks that ship with macOS.

```sh
git clone https://github.com/janehwzn/sprout-diary.git
cd sprout-diary
./Scripts/build.sh
open "build/Sprout Diary.app"
```

Drag the built app to Applications to keep it handy. On first launch, choose a diary password and press <kbd>⌘</kbd><kbd>N</kbd> to write your first entry. The interface is currently in Simplified Chinese.

## Privacy and password

The app works offline, without an account. Entries, moods, dates, and tags are stored together in an encrypted local vault at `~/Library/Application Support/Quietleaf/journal.vault`. The folder name comes from an earlier version of the app.

The vault uses AES-GCM with a password-derived key. Keep your password somewhere safe. The app has no password recovery. Markdown exports are readable plaintext files.

## 简体中文

**小芽日记**是免费的开源 Mac 日记。可以记录心情、按日历和标签翻看日记、搜索正文，也可以把单篇或全部日记导出为 Markdown。

用上面的命令编译并打开应用。首次打开时设置日记密码，按 <kbd>⌘</kbd><kbd>N</kbd> 开始写。日记库加密保存在本机，忘记密码后无法恢复。导出的 Markdown 是明文。

## License

[MIT](LICENSE)
