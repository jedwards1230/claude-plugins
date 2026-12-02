---
description: "Fix a width binding loop"
tags: [trigger, positive]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

I'm getting `Binding loop detected for property "width"` from this delegate. How do I fix it?

```qml
Item {
    width: label.implicitWidth + 20
    Text { id: label; text: model.name; width: parent.width - 20 }
}
```
