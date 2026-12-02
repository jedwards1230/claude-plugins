---
description: "Review an HCL diff that leaks a secret"
tags: [trigger, positive]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Review this .tf before I apply it:

```hcl
resource "github_actions_secret" "tokens" {
  count           = length(var.repos)
  repository      = var.repos[count.index]
  secret_name     = "DEPLOY_TOKEN"
  plaintext_value = var.deploy_token
}

output "token" {
  value = var.deploy_token
}
```
