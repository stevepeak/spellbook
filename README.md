# 🪄 Swoosh - Magic Wand Desktop App

A magical macOS desktop app that lets you create sparkles and pixie dust effects on your screen!

## How to Use

1. **Launch Swoosh** - You'll see a 🪄 icon in your menu bar
2. **Hold ESC** - The cursor transforms into a magic wand
3. **Click and drag** - Create beautiful sparkle trails wherever you move!
4. **Release ESC** - The overlay disappears and normal desktop resumes

## Features

- ✨ Beautiful multi-colored sparkles (gold, pink, blue, white, lavender, mint)
- 🌟 Multiple sparkle shapes (stars, circles, diamonds, pixie dust)
- 💫 Realistic physics with gravity and fading effects
- 🎆 Burst effect when you release the mouse click
- 🖥️ Works as a transparent overlay on your entire screen

## Building & Running

### Using Swift Package Manager

```bash
cd Swoosh
swift build
swift run
```

### Or Build a Release

```bash
cd Swoosh
swift build -c release
.build/release/Swoosh
```

## Requirements

- macOS 13.0 (Ventura) or later
- **Accessibility permissions** - The app needs accessibility access to monitor the ESC key globally

## Granting Accessibility Permissions

1. Go to **System Settings** → **Privacy & Security** → **Accessibility**
2. Click the **+** button
3. Navigate to the Swoosh app and add it
4. Toggle the switch to enable access

## Technical Notes

- The app runs as a menu bar application
- Creates a transparent overlay window at screen-saver level
- Uses Core Graphics for efficient sparkle rendering
- 60 FPS animation for smooth particle effects

