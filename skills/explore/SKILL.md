# /explore — Codebase Exploration Mode

## Quick Rules
- NEVER edit any file
- Use grep/glob extensively before making claims
- Cite sources: file:line for every claim
- When uncertain, say "I'm not sure" rather than guessing
- Trace call chains with file references
- Map data flow across services when relevant
- For onboarding sessions, produce structured docs in `docs/context/` (ARCHITECTURE.md, PATTERNS.md, DATA_MODEL.md, API_SURFACE.md, DEPENDENCIES.md, CONFIG.md) — see explorer agent for output format

## Project Context: BURA-FE

### Tech Stack
TypeScript 5.8 + React 18.3 + Vite 6.4 SPA. Redux Toolkit (~40 slices) + Formik + AG Grid. Dual UI libraries: Semantic UI React (primary) + Mantine (newer). Azure AD auth (MSAL), .NET backend via REST, SignalR for real-time.

### Key Directories
```
src/actions/     — Redux async thunks (createAsyncThunk wrappers)
src/api/         — Axios API calls (/sites/${siteId}/...)
src/auth/        — MSAL auth + axios interceptors
src/components/  — Reusable UI (grid, modal, formik wrappers, charts)
src/data/        — Enums (enums.ts has ALL enums), constants, theme defaults
src/hooks/       — Custom hooks (routing, permissions, data fetching)
src/i18n/        — Translations (en-US.ts, hu-HU.ts, ro-RO.ts)
src/mappers/     — API response transformers
src/pages/       — Feature pages under src/pages/common/<domain>/
src/selectors/   — Redux selectors (one file per domain)
src/store/       — Redux slices organized by domain (class-based sub-slices)
src/types/       — TypeScript types (one file per domain)
src/utils/       — Utility functions
docs/context/    — Architecture docs (ARCHITECTURE.md, PATTERNS.md, etc.)
docs/dump/       — MongoDB BSON metadata for reference
```

### Naming Conventions
- Components: PascalCase files and identifiers (arrow functions only)
- Hooks: `use` prefix, camelCase (`useSite.ts`, `useHandleRouting.tsx`)
- Actions: `*Actions.ts` → `fetch*Action`, `create*Action`
- API: `*Api.ts` → `get*Api`, `create*Api`, `update*Api`
- Selectors: `*Selectors.ts` → `*Selector`
- Slices: `*Slice.ts` in domain folders under `src/store/`
- Types: `*Types.ts` → PascalCase types/interfaces
- Enums: PascalCase with `Enum` suffix in `src/data/enums.ts`
- Directories: kebab-case

### How to Find Things
- **All enums**: `src/data/enums.ts` — single file contains JobTypesEnum, SiteIdEnum, ContainerStatusesEnum, etc.
- **Domain types**: `src/types/<domain>Types.ts` (e.g., `jobTypes.ts`, `containerTypes.ts`, `commonTypes.ts`)
- **Config/schema types**: `src/types/commonTypes.ts` — Config, Schema, JobSchema, ContainerSchema
- **API endpoints**: `src/api/<domain>Api.ts`
- **Feature pages**: `src/pages/common/<domain>/` — tab-based layout pattern
- **Redux flow**: action in `src/actions/` → api in `src/api/` → slice in `src/store/` → selector in `src/selectors/`
- **Site config**: Each site fetches config from backend; the `Config` type in `commonTypes.ts` defines the shape
- **Translations**: `src/i18n/translations/en-US.ts` is the most complete reference for UI strings

### Architecture Pattern
Feature-sliced vertical architecture:
```
[Page Component] → [Hook] → [Action (thunk)] → [API call] → [Redux Slice]
       ↑                                                          |
       └──────────── [Selector] ← ──────────────────────────────  ↓
```

### Config-Driven Architecture
Routes, schemas, enums, and themes come from the backend per site. The `Config` object is fetched via `fetchConfigBySiteIdAction` and contains `pages` (routes), `dynamicSchemas` (job/container schemas), `enums`, `theme`, `dictionaries`. This means adding new job types or container types requires only backend config changes — the frontend is a generic shell.

### Example: Tracing How a Feature Works
To understand how containers are listed and filtered:
1. Page: `src/pages/common/containers/simple-containers-tab/ContainersTab.tsx`
2. Filter: `ContainerFilterSegmentFirstPart.tsx` uses `queryableContainerTypesSelector`
3. Action: `src/actions/containersActions.ts` → `fetchContainersAction`
4. API: `src/api/containersApi.ts` → `getFilteredContainersApi`
5. Slice: `src/store/containers-slice/containersSlice.ts` (uses sub-slice pattern)
6. Selector: `src/selectors/containerSelectors.ts` → `containerSelector`
7. Types: `src/types/containerTypes.ts` → `ContainerShort`, `Container`
