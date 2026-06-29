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

## Project Context: BURA-FE

### Tech Stack
TypeScript 5.8 + React 18.3 + Vite 6.4 SPA. Redux Toolkit (~40 domain slices) + Formik + AG Grid. Dual UI: Semantic UI React (primary) + Mantine (newer). Azure AD auth, .NET backend via REST, SignalR real-time.

### Architecture — Feature-Sliced Verticals
Every domain feature cuts through these layers in order:
```
types/ → api/ → actions/ → store/ → selectors/ → pages/
```
Plans MUST address each layer. Missing a layer creates runtime or type errors.

### Phasing Considerations

#### Phase 1 — Types & API (Backend Contract)
Always start with types and API layer. These define the data contract:
- `src/types/<domain>Types.ts` — TypeScript types matching backend DTOs
- `src/api/<domain>Api.ts` — Axios functions calling REST endpoints
- All endpoints are site-scoped: `/sites/${siteId}/...`
- Check if backend changes are needed (new endpoints, schema changes)

#### Phase 2 — State Management (Redux)
- `src/actions/<domain>Actions.ts` — `createAsyncThunk` wrappers
- `src/store/<domain>-slice/<domain>Slice.ts` — Redux slice
- `src/selectors/<domain>Selectors.ts` — Typed selectors
- For complex domains, plan sub-slice composition (FilterSubSlice, PaginationSettingsSubSlice)
- Register new slice in `src/store/index.ts` (combineReducers)
- If slice needs persistence, add to `persistConfig.whitelist`

#### Phase 3 — UI Components
- `src/pages/common/<domain>/` — Page components (tab-based layout)
- Reusable components in `src/components/`
- Check which UI library to use: Semantic UI React (primary) or Mantine (newer)
- For form-driven features: schema comes from backend config, use `useDynamicForm`
- For grid-based features: use AG Grid wrappers from `src/components/grid/`

#### Phase 4 — Integration & Config
- Translations: ALL user-facing strings in `en-US.ts`, `hu-HU.ts`, `ro-RO.ts`
- If config-driven: plan backend config changes (new schemas, routes, enums)
- If route-based: check `useHandleRouting` and backend `Config.pages`
- If permission-gated: verify `UserPermissionEnum` values exist

#### Phase 5 — Tests & Verification
- Unit tests: `src/unit-tests/<domain>.test.ts` (Vitest)
- E2E tests: `cypress/` (if applicable)
- Lint: `npm run lint`
- Build: `npm run build` (catches type errors Vite doesn't surface in dev)

### Cross-Cutting Concerns to Address in Plans

#### Multi-Site Impact
BURA serves 12 sites with different configurations. Plan whether changes are:
- Universal (all sites) — modify shared code only
- Site-type-specific (POWA, POFA, LYO, MIPO, CMMS) — may need config changes per site type
- Single-site — may need backend config changes for that site only

#### Config vs Code
Many features that look like they need frontend code changes actually need backend config changes:
- New job types → backend `dynamicSchemas.jobs[]` config
- New container types → backend `dynamicSchemas.containers[]` config
- New form fields → backend `Schema[]` in the job/container schema
- Route changes → backend `Config.pages[]`

Always identify whether the change belongs in frontend code, backend config, or both.

#### Backward Compatibility
- Redux persist: changing slice shapes breaks existing users' localStorage
- i18n keys: removing keys breaks sites still using older translations
- API contracts: new required fields need backend coordination

### Example: Planning a New Job Type Feature
```markdown
## Phase 1 — Types & API
**Scope**: `src/types/jobTypes.ts`, `src/api/jobsApi.ts`, `src/data/enums.ts`
**Depends on**: Backend endpoint exists for new job type
- [ ] Add new `JobSubTypesEnum` value in `enums.ts`
- [ ] Add any new types needed in `jobTypes.ts`
- [ ] Verify existing API functions handle the new subtype (usually no changes needed)

## Phase 2 — State Management
**Scope**: No changes expected (existing job slice handles all types)
**Depends on**: Phase 1
- [ ] Verify `jobsSlice` extra reducers handle the new action payloads

## Phase 3 — UI (if custom rendering needed)
**Scope**: `src/pages/common/jobs/job-details/management-tab/`
**Depends on**: Phase 1
- [ ] Check if existing generic job detail rendering works
- [ ] If custom UI needed, add conditional rendering in `JobManagementTab.tsx`

## Phase 4 — Config & i18n
**Scope**: Backend config, `src/i18n/translations/`
**Depends on**: —
- [ ] Add backend config for new job schema (dynamicSchemas.jobs[])
- [ ] Add translation keys in en-US.ts, hu-HU.ts, ro-RO.ts
- [ ] Configure route in backend Config.pages

## Phase 5 — Tests
**Scope**: `src/unit-tests/`, `cypress/`
**Depends on**: Phase 1–4
- [ ] Add unit tests for any new utility functions
- [ ] Run full test suite: `npm test`
- [ ] Run lint: `npm run lint`
```
