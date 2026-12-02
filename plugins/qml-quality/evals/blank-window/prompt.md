---
description: "Diagnose a component that parses but renders blank"
tags: [trigger, positive]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

This file passes qmlformat but the window is completely blank when Quickshell loads it:

```qml
import QtQuick

Rectangle {
    signal clicked()
    property bool active
    signal activeChanged()
    Keys.onPressed: event => { if (event.key === Qt.Key_Return) clicked() }
}
```
