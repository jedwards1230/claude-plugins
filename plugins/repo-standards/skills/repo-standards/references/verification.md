# Verification by changed surface

For full-tier repos, make `docs/testing.md` or its equivalent a decision guide, not a test catalog.
A short table can be enough. Choose checks for **everything the change affects**: a shared parser
may affect both a CLI and a browser even when neither entry point changed.

## What the guide must answer

1. **Start safely.** How can someone reach a representative state? Link setup, fixtures or a
   disposable environment. If it needs a device, credentials or approval, name the limit and
   the safe subset. A test procedure never grants permission to deploy or mutate live data.
2. **Choose the check.** For each relevant surface, give a real command, named test or repeatable
   procedure, representative input and observable expected result. Include significant failure
   paths. Link longer recipes from here, e.g. `testing/browser.md`.
3. **Know the limits.** Distinguish local, PR, scheduled and manual checks. Identify gaps and
   who can finish a restricted check. Link actual workflows and tests instead of copying them.
4. **Keep regressions visible.** For a fix, prefer a focused test that fails on the old behavior.
   When automation isn't practical, preserve a reproducible scenario and its expected result.

No universal command, framework, coverage percentage, screenshot quota or local server required.
A missing check is a capability gap, even if the guide accurately documents its absence.

## Examples, not a checklist

| Changed surface | Evidence suited to it |
|---|---|
| Web, app, terminal UI | Exercise the affected flow in the rendered client; inspect the resulting state. |
| CLI | Run against a fixture; check output, exit status and side effects, including invalid input. |
| API or MCP | Use a client to exercise the operation; check the response and an expected rejection. |
| Library | Run a consumer-facing test against the public interface, including compatibility where relevant. |
| Infrastructure | Validate and inspect the rendered diff or plan. Separately check health after an authorized rollout. |
| Firmware | Compile for the target board; record the physical input and expected device response separately. |
| Skill or prompt | Try a realistic task in a fresh session and a near miss; check the outcome as well as activation. |
| Documentation | Resolve links and follow the changed instructions in a clean, safe environment. |

## Visual and interactive changes

Pick dimensions by risk. A spacing fix may need only rendered inspection. A new dialog may need
keyboard focus and dismissal, narrow and wide layouts, populated and empty states, loading and
failure paths. Document the data, steps, expected behavior and relevant browsers or devices.
Use interaction assertions for behavior and visual inspection or comparisons for layout. A
screenshot doesn't show that a control works; a passing DOM assertion doesn't show it fits.

**Example:** Load a list with a long filename at phone width. Open its menu, choose Rename,
cancel, and confirm the name is unchanged, focus returns and the menu didn't clip. Preserve
this scenario if it caught a bug. Report which client was actually used: desktop WebKit at
phone width isn't an iPhone test.

## Reporting and enforcement

In a PR, state the check, environment, observed result and what remains unverified. Include
sanitized evidence when useful, not a mandatory artifact. For example: “Chromium, 390 px:
Rename stayed visible; cancel restored focus. Physical phone not tested.”

Keep three claims separate: **a procedure is documented**, **a meaningful check runs** and
**a failing check blocks merge**. Trace each claim to its own evidence: guide, test and workflow
(including triggers and skipped paths), then active rules and matching check names. Prefer
requiring reliable PR checks where available; an optional job isn't a required gate. A workflow
file, a green placeholder or an advisory AI review alone doesn't enforce a behavior.
