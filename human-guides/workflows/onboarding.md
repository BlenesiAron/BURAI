# Workflow: Onboarding

> How to set up your BURAi system when you join a new project.
> Goal: Go from zero to productive BURAi coding in 1-2 hours.

## What You Bring (no changes needed)

Your `.burai/agents/*.md` files are universal — they work on any project, any language, any stack.
Your `.burai/workflows/*.md` and `.burai/checklists/*.md` are also universal.

## What You Rebuild (project-specific)

- `CLAUDE.md` / `GEMINI.md` — project context for AI tools
- `docs/context/` — structured architecture and codebase documentation
- `.burai/skills/` — project-specific examples, traps, patterns
- `docs/tasks/` — task folders for plans, notes, and work artifacts

---

## Session 1: Set Up BURAi Engine
```
Copy the .burai/ folder from the BURAi engine repository into the root
of your project repository.
```

## Session 2: Explore & Generate Project Context (20-30 min)

```
MODE: explore
SCOPE: the entire repo root
CONTEXT: I'm new to this project. I don't know the codebase.
  Explore the codebase, then produce structured documentation.
CONSTRAINT: Do NOT change any source code. Only read, report, and create
  the output files below.
DONE WHEN: The following files are created:

  1. docs/context/ARCHITECTURE.md — high-level architecture map containing:
     - Directory structure and what each top-level dir does
     - Architecture pattern (monolith, microservices, hexagonal, MVC, etc.)
     - Module boundaries and dependency flow between layers
     - Entry points (main files, API routes, CLI commands)
     - Service boundaries and communication methods
     - Deploy process (CI/CD, environments)
     - ASCII diagram of the architecture if useful

  2. docs/context/PATTERNS.md — coding conventions and patterns:
     - Code style conventions (tabs/spaces, formatting, linting)
     - Naming conventions (files, classes, functions, variables)
     - Import/module patterns
     - How services/components are structured
     - Exception/error handling patterns
     - DTO/data transfer patterns
     - Test patterns and test framework usage

  3. docs/context/DATA_MODEL.md — data layer documentation:
     - Key entities and their relationships
     - Database/schema overview
     - ORM/data access patterns used
     - Migration approach (if applicable)
     - Data flow across service boundaries

  4. docs/context/API_SURFACE.md — interface documentation:
     - REST/GraphQL/gRPC endpoints and their purpose
     - CLI commands (if applicable)
     - Request/response patterns
     - Authentication/authorization approach
     - External API integrations

  5. docs/context/DEPENDENCIES.md — dependency and config documentation:
     - Tech stack (languages, frameworks, databases, infra) with versions
     - Key external dependencies and what they're used for
     - Key config files and their purpose
     - Environment variables
     - How to run the app locally (dev commands)
     - How to run tests (test commands, test framework)

  6. docs/context/CONFIG.md — config-driven architecture documentation:
     - Where config is stored in the database (MongoDB structure)
     - Config document structure (site-specific vs generic parts)
     - Relationship between sites and configs
     - Dynamic schemas (jobs, containers, permanent containers) — props and behavior
     - How the frontend receives and uses the config
     - Which parts of the UI are influenced by the config
     - Schema vs instance correlation (schema as template, instance as data)

  7. CLAUDE.md — concise project context file (auto-read by AI tools),
     using this template:

     ```markdown
     # Project: [Name]

     ## Quick Overview
     [2-3 sentences about what the project does]

     ## Tech Stack
     - [Language] [version], [Framework] [version]
     - [Database], [ORM/data layer]
     - [Other key technologies]

     ## Build & Run
     [commands to build and run the project locally]

     ## Test Commands
     # Unit tests
     [command]

     # Integration tests (prerequisites: [list any needed services])
     [command]

     # Single test file
     [command]

     ## Project Structure
     See docs/context/ARCHITECTURE.md for detailed architecture.

     ## Coding Conventions
     See docs/context/PATTERNS.md for patterns and conventions.

     ## Key Files
     - [path] — [brief description]
     - [path] — [brief description]

     ## Environment Variables
     - [VAR_NAME] — [purpose]

     ## Important Context
     - docs/context/ARCHITECTURE.md
     - docs/context/PATTERNS.md
     - docs/context/DATA_MODEL.md
     - docs/context/API_SURFACE.md
     - docs/context/DEPENDENCIES.md
     - docs/context/CONFIG.md

     ## Common Gotchas
     - [gotcha discovered during explore]

     ## Rules
     - Always follow existing patterns — check similar code before creating new
     - [project-specific rules]
     ```

Use @.burai/agents/explorer.md
```

After this session, copy relevant sections to `GEMINI.md` if you use Gemini CLI.

## Session 3: Establish Feedback Loop (10-15 min)

The agent can only verify its own work if it can run tests. This session ensures
the test feedback loop works before you start real tasks.

```
MODE: explore
SCOPE: the entire repo root
CONTEXT: I need to verify that all test suites run from the command line.
  Try running unit tests, integration tests, and any other test suites
  you can find. Document what works and what doesn't.
CONSTRAINT: Do NOT change any source code. Only run tests, diagnose
  blockers, and update documentation.
DONE WHEN: The following are confirmed and documented in CLAUDE.md:

  1. Unit tests — working CLI command that runs unit tests
  2. Integration tests — working CLI command (if they exist), plus any
     prerequisites (Docker containers, env vars, test databases, etc.)
  3. E2E tests — working CLI command (if they exist)
  4. Any blockers — tests that fail, missing dependencies, environment
     issues that need manual setup

  If any test suite cannot run without manual intervention, document
  what's needed so we can fix it.

Use @.burai/agents/explorer.md
```

### If tests don't run cleanly
Fix environment issues in a follow-up implementation session before proceeding:

```
MODE: implement
SCOPE: test configuration, docker-compose, CI config
CONTEXT: Test suite doesn't run cleanly. Fix the blockers identified
  in the previous session.
CONSTRAINT: Only fix test infrastructure — do not change application code.
DONE WHEN: Test commands documented in CLAUDE.md run successfully.
```

### Optional: E2E verification for UI projects
If the project has a frontend, consider setting up E2E verification. Choose
the technique that fits your stack:

- **Playwright** — browser automation, good for complex UI flows
- **Chrome MCP / browser tools** — lightweight, good for visual verification
- **API-level testing** — if the UI is thin, test the API directly
- **Screenshot comparison** — for visual regression testing

Document the chosen approach and commands in CLAUDE.md.

## Session 4: Adapt Skills (15-20 min)

```
MODE: implement
SCOPE: .burai/skills/
CONTEXT: Adapt all skills to this new project. Use CLAUDE.md and
  docs/context/ files as source material.
CONSTRAINT: Do NOT modify .burai/agents/ files — those are universal.
  Only update the skill SKILL.md files and add example files.
DONE WHEN: Each skill contains:
  1. Project-specific context (tech stack, architecture rules)
  2. Common traps for this stack (framework gotchas, API quirks)
  3. At least 1 concrete example from this project's codebase
  4. Import/naming patterns specific to this project

Skills to update:
  - /plan — add project-specific phasing considerations
  - /debug — add stack-specific traps and common error patterns
  - /implement — add code style, test patterns, import conventions
  - /review — add architecture rules to check against
  - /explore — add key directories and naming conventions
```

## Session 5 (Optional): First Real Task as Validation

Pick a small, low-risk task (bug fix or minor feature) and run through the
full workflow to validate your setup:

```
MODE: debug (or implement)
SCOPE: [small, well-defined area]
CONTEXT: First task on this project — validating my BURAi coding setup.
DONE WHEN: Task completed, tests pass, and the setup felt effective.
```

After this session, do a post-session review (.burai/checklists/post-session.md):
- Did the CLAUDE.md provide enough context?
- Did the docs/context/ files give the agent enough architectural understanding?
- Did the skills catch project-specific traps?
- What's missing? Update CLAUDE.md, docs/context/, and skills accordingly.

---

## Checklist Summary

- [ ] Session 1: Copy .burai/ into your project repo
- [ ] Session 2: Explore + docs/context/ (6 files) + CLAUDE.md — structured documentation created
- [ ] Session 2 (optional): GEMINI.md — copied if using Gemini CLI
- [ ] Session 3: Feedback loop — test commands verified and documented in CLAUDE.md
- [ ] Session 4: Skills — project-specific examples and traps added
- [ ] Session 5: Validation — first real task completed successfully
- [ ] Post-session review — gaps identified and filled

## Time Estimate

| Session | Duration | Output |
|---------|----------|--------|
| Set up BURAi engine | 5 min | .burai/ folder in your project repo |
| Explore + docs/context/ + CLAUDE.md | 20-30 min | 6 structured context docs + project context file |
| Feedback loop | 10-15 min | Verified test commands documented in CLAUDE.md |
| Skills | 15-20 min | Adapted skill files |
| Validation | 15-20 min | First completed task |
| **Total** | **~1 - 1.5 hours** | **Ready to BURAi-code** |

## Tips for Large Legacy Codebases

- Don't try to understand everything in Session 2. Focus on the area you'll work in first.
- If the repo is huge (>1000 files), scope the explore session to one module/service at a time. Create docs/context/ files for each module incrementally rather than trying to document everything at once.
- Ask the team for their "if you could only read 5 files, which ones?" — add those to CLAUDE.md Key Files.
- Legacy projects often have undocumented conventions. As you discover them, add to docs/context/PATTERNS.md immediately.
- If there are no tests, your first real task should be adding test infrastructure — BURAi coding without tests is flying blind.
- Start with ARCHITECTURE.md and DEPENDENCIES.md — these provide the most immediate value. Fill in DATA_MODEL.md, API_SURFACE.md, and PATTERNS.md as you work in specific areas.
