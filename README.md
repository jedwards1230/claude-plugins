# Claude Plugins

Public marketplace for reusable Claude Code plugins.

Plugins with personal or homelab-specific conventions are maintained separately in a private marketplace.

## Installation

```bash
/plugin marketplace add jedwards1230/claude-plugins
/plugin install <plugin-name>@jedwards1230-plugins
```

Browse [`plugins/`](plugins/) for what's available; for example, [`animated-short`](plugins/animated-short/)
makes short narrated animated films (explainers, stories, promos) from one round of questions.

[repo-standards](plugins/repo-standards/skills/repo-standards/SKILL.md) covers GitHub settings,
[task-based documentation](plugins/repo-standards/skills/repo-standards/references/knowledge-base.md)
and [how to check changes](plugins/repo-standards/skills/repo-standards/references/verification.md).
For visible UI changes, [show the result in the PR description](plugins/repo-standards/skills/repo-standards/references/verification.md#visual-evidence-in-the-pr) before review, without waiting for a request.

## Development

From a local clone:

```bash
/plugin marketplace add .
/plugin validate .
```

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for branching, commit, validation, and release conventions.
