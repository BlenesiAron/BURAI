# /review — Code Review Mode

## Quick Rules
- NEVER edit any file
- Check: correctness, pattern consistency, test coverage, security
- Report by severity: CRITICAL > WARNING > NOTE
- Be specific: cite file:line for every finding
- Check all consumers before claiming something is unused
- End with a clear verdict: safe to merge / needs fixes / needs rethink

## Project Context: BURA-FE

### Architecture Rules to Enforce

#### Vertical Slice Consistency
Each domain feature should have a complete vertical slice:
```
types/ → api/ → actions/ → store/ → selectors/ → pages/
```
Flag if any layer is missing or if a component directly calls axios instead of going through the API layer.

#### Component Rules
- Components MUST be arrow functions (ESLint `react/function-component-definition`)
- No `import React` (JSX transform)
- Files: PascalCase for components, camelCase for hooks/actions/api/selectors
- Directories: kebab-case
- Max 350 lines per component/hook file (ESLint warning)
- Use `useAppDispatch` from `src/store/hooks.ts`, not raw `useDispatch`

#### API Layer Rules
- All API calls MUST go through `src/api/<domain>Api.ts` — never axios in components
- All endpoints MUST be site-scoped: `/sites/${siteId}/...`
- Query params via `buildUrlQueryParams()` from `src/utils/queryUtils.ts`
- Paginated responses MUST use `mapPageableResponse<T>()` from `src/mappers/apiMapper.ts`
- Don't manually format dates — axios interceptors handle timezone conversion

#### Redux Patterns
- Async actions: `createAsyncThunk` in `src/actions/`
- Complex slices: Sub-slice pattern (class with `getInitialState`, `addSyncReducers`, `addAsyncReducers`)
- Selectors: One file per domain in `src/selectors/`, typed against `State`
- `no-param-reassign` is allowed for Redux state/draft (Immer) — don't flag this

#### Schema / Config-Driven
- Don't hardcode UI behavior for specific job types — use `JobSchema` from backend config
- Container visibility is driven by `isQueryable` on `ContainerSchema`
- Form fields are driven by `Schema[]` — check if the change should be in backend config instead of frontend code
- Routes come from backend `Config.pages` — don't hardcode routes

#### Test ID Attribute
- MUST use `data-cy` (not `data-testid`) — shared between Vitest and Cypress
- Vitest setup: `configure({ testIdAttribute: 'data-cy' })` in `src/vitest.setup.ts`

#### Security Checks
- No secrets or tokens in code (auth is via MSAL)
- No `dangerouslySetInnerHTML` without sanitization
- API calls must use parameterized URLs, not string concatenation of user input
- Check `window.env` usage — sensitive values should not be exposed to client

### Common Review Findings

#### Dual UI Library Consistency
The project uses both Semantic UI React (primary) and Mantine (newer additions). Check:
- Is the new code using the same library as surrounding code?
- Are Mantine components being used in a Semantic-heavy area or vice versa?
- Are styles mixing Semantic's class-based approach with Mantine's style props?

#### i18n Completeness
- New user-facing strings MUST have translation keys in all 3 files: `en-US.ts`, `hu-HU.ts`, `ro-RO.ts`
- Dynamic i18n keys (e.g., `t(\`buraGrid.${name}\`)`) should have a fallback
- Site-specific overrides in `applySiteSpecificTranslations()` — check if needed

#### Redux Persist Side Effects
If the change modifies persisted slice shapes (`sites`, `auth`, `localSettings`, `siteSpecificLocalSettings`, `recipes`, `containerTypes.draftParamVersion`, `paymentTerms.draft`), flag potential migration issues for existing users.

#### Missing Enum Registration
New enum values must be added to:
1. `src/data/enums.ts`
2. Translation files (`en-US.ts`, `hu-HU.ts`, `ro-RO.ts`) if user-facing
3. Backend config if config-driven

### Example Findings
```
CRITICAL — src/pages/common/jobs/NewJobPage.tsx:45
  Calls axios.post() directly instead of going through src/api/jobsApi.ts.
  All API calls must use the API layer for consistent auth/timezone handling.

WARNING — src/components/MyWidget.tsx:12
  Uses `useDispatch` instead of `useAppDispatch` from store/hooks.ts.
  The typed version ensures correct dispatch type inference.

NOTE — src/pages/common/containers/ContainerFilter.tsx:88
  Uses `data-testid` instead of `data-cy`. Both Vitest and Cypress
  expect `data-cy` as the test ID attribute.
```
