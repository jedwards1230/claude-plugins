---
description: "Review an error type for idiom"
tags: [trigger, positive]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Can you review this error type? I want to know if it's idiomatic before I build on it.

```rust
pub enum Error { Io(String), Parse(String), Other(String) }

impl From<std::io::Error> for Error {
    fn from(e: std::io::Error) -> Self { Error::Io(e.to_string()) }
}
```
