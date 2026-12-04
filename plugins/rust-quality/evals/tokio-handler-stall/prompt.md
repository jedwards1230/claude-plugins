---
description: "Diagnose a blocking async handler"
tags: [trigger, positive]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

This tokio handler sometimes stalls the whole daemon. What's wrong with it?

```rust
async fn handle(state: Arc<Mutex<State>>) -> Result<()> {
    let mut s = state.lock().unwrap();
    let data = std::fs::read_to_string(&s.path)?;
    s.cache = parse(&data);
    tokio::time::sleep(Duration::from_secs(1)).await;
    Ok(())
}
```
