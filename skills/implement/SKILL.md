# /implement — Test-Driven Implementation Mode

## Quick Rules
- Confirm SCOPE before writing any code
- Write/update tests FIRST
- Run tests after every meaningful change (`npm test`)
- Stay within declared scope — do not touch unrelated files
- Do not refactor, add docstrings, or "improve" code beyond what's requested
- If you discover out-of-scope issues, NOTE them but don't fix them
- Follow existing code patterns exactly

## Project Context: BURA-FE

### Code Style (ESLint-Enforced)
- 2-space indentation, 130 char max line length
- Single quotes, required semicolons, trailing commas
- Arrow functions ONLY for components (`react/function-component-definition` rule)
- No `import React` needed (JSX transform)
- No `console.log` — only `console.warn` and `console.error`
- `no-param-reassign` exception: Redux state and `draft` can be mutated (Immer)
- Pre-commit: Husky + lint-staged runs `eslint --fix`

### Naming Conventions
```
Files:
  Components     → PascalCase.tsx        (ContainerDetails.tsx)
  Hooks          → camelCase.ts          (useSite.ts, useHandleRouting.tsx)
  Actions        → camelCaseActions.ts   (containersActions.ts)
  API            → camelCaseApi.ts       (containersApi.ts)
  Selectors      → camelCaseSelectors.ts (containerSelectors.ts)
  Types          → camelCaseTypes.ts     (containerTypes.ts)
  Slices         → camelCaseSlice.ts     (containersSlice.ts)
  CSS Modules    → PascalCase.module.css (App.module.css)
  Directories    → kebab-case            (container-types-slice/)

Code:
  Components     → PascalCase arrow fn   (const MyComponent = () => { ... })
  Hooks          → use prefix            (useSite, useHandleConfig)
  Actions        → *Action suffix        (fetchContainersAction)
  API fns        → *Api suffix           (getFilteredContainersApi)
  Selectors      → *Selector suffix      (containerSelector)
  Enums          → PascalCase + Enum     (JobTypesEnum, SiteIdEnum)
  Types          → PascalCase            (ContainerShort, PageableData<T>)
  Constants      → UPPER_SNAKE_CASE      (OPTION_LIST_PAGE_SIZE)
  Booleans       → predicate prefix      (isVisible, hasPermission, canEdit — NOT visible, edit)
  Handlers       → <action>Handler       (submitHandler, clickHandler — NOT handleSubmit, onChange)
  Props          → always camelCase      (<MyComponent myProp={...} /> — NOT MyProp)
```

### Import Patterns
```typescript
// 1. External libraries
import { useState, useCallback, useMemo } from 'react';
import { useSelector } from 'react-redux';
import { map, find, isEmpty } from 'lodash';
import { Button, Icon } from 'semantic-ui-react';

// 2. Internal imports (relative paths — NO absolute imports from src/)
import { useAppDispatch } from '../../store/hooks';
import { useSite } from '../../hooks/useSite';
import { fetchContainersAction } from '../../actions/containersActions';
import { containerSelector } from '../../selectors/containerSelectors';
import { ContainerShort } from '../../types/containerTypes';
import { SiteIdEnum, JobTypesEnum } from '../../data/enums';

// 3. CSS last
import styles from './MyComponent.module.css';
```

### New Feature Vertical Slice
When adding a new domain feature, create files in this order:
1. `src/types/<domain>Types.ts` — TypeScript types
2. `src/api/<domain>Api.ts` — API call functions
3. `src/actions/<domain>Actions.ts` — Redux async thunks
4. `src/store/<domain>-slice/<domain>Slice.ts` — Redux slice (use sub-slice pattern for complex domains)
5. `src/selectors/<domain>Selectors.ts` — Redux selectors
6. `src/pages/common/<domain>/` — Page components

### Component Template
```typescript
import { useSelector } from 'react-redux';
import { useAppDispatch } from '../../store/hooks';
import { useSite } from '../../hooks/useSite';

type Props = {
  dataCyPrefix: string;
};

const MyComponent = ({ dataCyPrefix }: Props) => {
  const dispatch = useAppDispatch();
  const { selectedSite } = useSite();

  return (
    <div data-cy={`${dataCyPrefix}-container`}>
      {/* content */}
    </div>
  );
};

export default MyComponent;
```

### Component Body Arrangement (strict ordering)
`useParams/useTranslation → useSelector → useState → useCallback/useMemo → innerFunctions → useEffect`

A member may move lower only if it depends on something declared below its default position — but only that member, not all of its type.

### TypeScript Conventions
- **No type annotation for initialized primitives**: `const total = 0;` not `const total: number = 0;`
- **Prefer `Pick` over `Omit`**: `type Info = Pick<Person, 'name' | 'age'>;`
- **One-line arrow functions without braces**: `(p) => doSomething(p)` not `(p) => { doSomething(p); }`
- **Return object literals in parentheses**: `() => ({ key: value })` not `() => { return { key: value }; }`
- **Always use curly braces** in if/else, even for one-liners

### React Conventions
- **State updates depending on previous state** — use callback form: `setState(prev => !prev)` not `setState(!state)`
- **JSX loop keys** — every mapped item must have a `key` using the iterator index
- **Inline style limits** — max 1 per component, max 3 CSS attributes; prefer CSS Modules for everything else
- **Complex data** — outsource object-like data to `.json` files in `src/data/`

### API Function Template
```typescript
import axios from 'axios';
import { SiteIdEnum } from '../data/enums';
import { buildUrlQueryParams } from '../utils/queryUtils';
import { PageableData, PaginationSettings } from '../types/commonTypes';
import { mapPageableResponse } from '../mappers/apiMapper';

export async function getFilteredItemsApi (
  { siteId, filter, pageIndex, pageSize }:
  { siteId: SiteIdEnum, filter?: ItemFilter } & PaginationSettings,
): Promise<PageableData<Item>> {
  const queryParams = buildUrlQueryParams({ ...filter, pageIndex, pageSize });
  const result = await axios.get(`/sites/${siteId}/items${queryParams}`)
    .then((res) => res.data);
  return mapPageableResponse<Item>(result);
}
```

### Redux Action Template
```typescript
import { createAsyncThunk } from '@reduxjs/toolkit';
import { getFilteredItemsApi } from '../api/itemsApi';
import { PageableData, PaginationSettings } from '../types/commonTypes';
import { Item } from '../types/itemTypes';

export const fetchItemsAction = createAsyncThunk<
  PageableData<Item>,
  { siteId: string } & PaginationSettings
>(
  'items/getItems',
  async (props) => getFilteredItemsApi(props),
);
```

### Test Patterns
- Test files: `src/unit-tests/*.test.ts`
- Framework: Vitest + `@testing-library/react` + `@testing-library/jest-dom`
- Test ID attribute: `data-cy` (NOT `data-testid`)
- Mocking: `vi.mock()` for modules, `vi.fn()` for functions
- Parameterized: `it.each([...])` for data-driven tests
- Run: `npm test` (all), `npm run test:watch` (watch mode)

### Context File Staleness Check
At the END of every implementation (after all code changes and tests pass), evaluate whether the changes you made would make any `docs/context/*.md` file inaccurate or incomplete. These are the context files:
- `ARCHITECTURE.md` — directory structure, module boundaries, provider hierarchy, deploy process
- `PATTERNS.md` — coding conventions, Redux patterns, API patterns, test patterns
- `DATA_MODEL.md` — entity relationships, data flow, schema system
- `API_SURFACE.md` — REST endpoints, auth, SignalR, external integrations
- `DEPENDENCIES.md` — tech stack versions, config files, dev/test commands
- `CONFIG.md` — MongoDB config structure, dynamic schemas, site type differences
- `DOMAIN.md` — domain vocabulary, entity lifecycles, job types, integrations

Trigger this check when the implementation does any of the following:
- Introduces a new external integration or service boundary
- Changes the authentication flow, interceptor behavior, or provider hierarchy
- Adds or removes an environment variable
- Changes how config-driven schemas work
- Modifies the vertical slice pattern or introduces a new architectural pattern

**Do NOT update the context files.** Instead, end your response with a clearly labeled notice:

```
---
CONTEXT FILES — may need update:
- docs/context/<FILE>.md — <one-line reason why it may be stale>
```

Only include files that are actually affected. If nothing is affected, omit the notice entirely.

### Common Traps to Avoid
- **Never call axios directly from components** — all API calls go through `src/api/`
- **Use `useAppDispatch`** (typed) instead of raw `useDispatch`
- **All endpoints are site-scoped**: `/sites/${siteId}/...`
- **Don't manually format dates for API calls** — axios interceptors handle timezone conversion
- **Use `data-cy` for test IDs**, not `data-testid`
- **Don't hardcode UI for specific job types** — use the Schema system from backend config
- **Check dual UI library**: Semantic UI React is primary; Mantine for newer additions. Check existing patterns before choosing.
- **Files over 350 lines** trigger an ESLint warning for components/hooks — split if needed
- **`lockedBy` stripping**: The frontend strips `lockedBy` from containers before sending updates to the backend
- **Environment variables**: At runtime in Docker, env vars come from `window.env` (injected by `create-env-js.sh`), not `process.env`. Use the `env` object from `src/common/env.ts`.
