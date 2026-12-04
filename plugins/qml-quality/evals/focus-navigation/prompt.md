---
description: "Add keyboard/gamepad focus navigation"
tags: [trigger, positive]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Add gamepad/keyboard navigation to this row of tiles so left/right moves focus and Enter activates the focused tile:

```qml
Row {
    Repeater {
        model: apps
        delegate: Tile { name: modelData.name }
    }
}
```
