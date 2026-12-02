---
description: "Fix error wrapping in a pgx query helper"
tags: [trigger, positive]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Our users handler swallows the real DB error. Can you fix the error handling here so callers can `errors.Is` against `pgx.ErrNoRows` and the log keeps the cause?

```go
func (s *Server) getUser(ctx context.Context, id int64) (*User, error) {
	var u User
	err := s.db.QueryRow(ctx, `SELECT id, name FROM users WHERE id = $1`, id).Scan(&u.ID, &u.Name)
	if err != nil {
		return nil, fmt.Errorf("get user failed: %v", err)
	}
	return &u, nil
}
```
