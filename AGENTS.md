# Repository guidance

## Documentation work

For project, product, technical, or operational documentation, use the `documentation-workflow` skill. Read the linked source and any template, separate confirmed facts from proposed decisions, save in the canonical location, and verify the saved artifact. When the document leaves decisions or delivery actions open, create linked, human-owned tracker tasks for review and for each independently answerable decision/action.

## Repository shape

This root is a Go workspace and a collection of Git submodules. Each submodule has its own history and may contain more specific instructions; read a submodule's `AGENTS.md` and README before changing it. Keep a change in the repository that owns the code. Update the parent repository's recorded submodule revision only when that revision change is part of the requested work.

Known areas:

| Path | Repository or role |
| --- | --- |
| `api-gateway` | Go API gateway submodule |
| `mdb-schemas` | Shared Go schemas and data access submodule |
| `services/users` | Go users service submodule |
| `services/kitchen` | Go kitchen service submodule |
| `services/p22194-god-svc` | Go service submodule |
| `services/mail` | Go service in the root repository |
| `services/find-my-trip` | Python service submodule |
| `services/searxng` | External service submodule |
| `clients/*` | Client application submodules |
| `cloudflare-worker` | Cloudflare Worker code |

The root `go.work` currently includes `api-gateway`, `mdb-schemas`, `services/kitchen`, `services/mail`, `services/users`, and `services/p22194-god-svc`. Check the target module's own `go.mod` and local instructions before choosing Go commands.

## Working safely

- Check `git status` in the root and every affected submodule before editing. Preserve existing user changes and unrelated submodule revisions.
- Inspect only files needed for the task. `.env` files may contain credentials; use `.env.example` to understand configuration and never print or copy secret values into documentation, logs, or commits.
- `Taskfile.yml` loads the root `.env`. Its targets include `init`, `update-submodules`, `run-gateway`, and service/client run targets. `init` and `update-submodules` change submodule state; use them only when the requested task needs that change.
- Root services are not one deployable application. Follow each service's local build, test, and deployment configuration.
- Keep API and schema changes compatible with their callers. Update or document affected client and service contracts when a change crosses repository boundaries.

## Validation

For a requested validation, use the affected module's documented commands and report the exact checks that ran. The root `Taskfile.yml` contains development/run tasks, not a repository-wide test target. Do not claim a service or integration check passed based only on a successful build or a different module's tests.

## Ticket progress and blockers

- Write every Linear ticket and subtask description using the ChatGPT project's writing instructions. Use short, direct bullets, descriptive names, and numbered steps when order matters. Add a meaningful emoji or icon to each main section heading so readers can scan it quickly (for example, 🎯 Outcome, 🚧 Blocker, 🛠️ Steps, ✅ Checks, or 📬 Review handoff). Choose headings that fit the ticket and use icons to support the text labels.
- For human review or intervention tickets, put the requested action near the top. Include runnable steps and the artifact or ticket links, say what evidence to report, and state what happens after the reviewer moves the subtask to **In Review**. Read back each ticket after saving to verify the formatting, links, and instructions.
- Carry an assigned ticket through its acceptance criteria. After completing a prerequisite or updating its status, start the next ready task; an assignment or status change alone does not start work.
- When a command, tool, dependency, or access path fails, investigate the cause and try available authorized recovery paths. Continue independent work and distinguish partial checks from the required verification. A single failure, an unavailable plugin, or a successful build is not a reason to declare the ticket complete or stop investigating.
- If an incomplete ticket must stop because a blocker cannot be resolved by the agent, create a focused subtask under the current ticket for each independently resolvable human action or decision. Assign each to **Pratham Sharma**, apply the exact existing label **`Needs Human Intervention`**, and leave it in **Todo**. State the issue, impact, evidence and attempts, exact input or action needed, and what the agent will do after resolution. Link the subtask from the parent; retain the parent as incomplete and preserve dependency blocks.
- If creating or updating the tracker fails, report the failure and the exact intended subtask in the handoff; do not claim the blocker is tracked. Reuse an existing matching open subtask rather than creating a duplicate. Keep credentials out of tickets, logs, and chat.
- When human review is needed, create a separate human-owned, labeled review subtask with the artifact link and decision requested. Move the parent to **In Review** when ready; keep the review subtask in **Todo** until Pratham answers and moves it to **In Review**. Validate the answer, record it, remove the label, and close the subtask only when resolved. Resume the parent and next ready task after the blocker or review is resolved.
