# /plan — Planning Mode

## Quick Rules
- NEVER edit, create, or modify any source code file
- ONLY create/edit markdown files in `docs/tasks/[yyyymmdd-task-name]/`
- Read source files to understand current state
- Use parallel agents to analyze multiple services/directories simultaneously
- Output a phased plan with file-by-file change lists, test commands, and rollback strategies
- Each phase MUST include **Scope** (explicit file list) and **Depends on** (phase dependencies or "—")
- Changes should be checkboxes for progress tracking

## Output Location
Create a task folder at `docs/tasks/[yyyymmdd-task-name]/` and write the plan to `PLAN.md` inside it. Group related artifacts (notes, test plans, API designs) in the same folder.
