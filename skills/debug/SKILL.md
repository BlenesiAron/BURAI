# /debug — Root Cause Analysis Mode

## Quick Rules
- NEVER change code before completing the full trace
- State your hypothesis BEFORE looking at code
- Trace the FULL call chain from entry point to error
- Show the data shape at each step
- Only propose a fix after presenting evidence of root cause
- Wait for user confirmation before implementing any fix
- After fixing, run the full test suite

## If Cross-Service
Use parallel agents to trace both sides of the service boundary simultaneously.

## Project Context: BURA-FE

### Tech Stack & Runtime
- TypeScript 5.8 + React 18.3 + Vite 6.4 dev server (port 3001)
- Redux Toolkit (~40 slices) with redux-persist
- Formik 2.4 + Yup for forms, AG Grid 34.3 for tables
- Dual UI: Semantic UI React + Mantine 8.3
- Axios with auth/timezone interceptors → .NET backend (port 5220)
- Azure AD (MSAL) auth, SignalR WebSocket notifications
- Tests: `npm test` (Vitest), `npm run lint` (ESLint)

### Common Error Patterns & Traps

#### Timezone / Date Bugs
Axios interceptors in `src/auth/axios.ts` automatically convert dates to/from site-specific UTC ISO format. If dates appear wrong:
- Check if the site's `timeZone` (from `Config.siteInfo.timeZone`) is correct
- Check if a date is being manually formatted before an API call (the interceptor already handles this)
- Check `convertDatesToISOString()` and `convertISOStringsToDates()` in the interceptor
- Date comparison bugs often stem from comparing ISO strings vs Date objects after interceptor conversion

#### Site ID Mismatch (Silent Action Drops)
The `siteIdCheckMiddleware` in `src/store/middlewares/siteIdCheckMiddleware.ts` silently drops Redux actions whose `siteId` doesn't match the current site. If an action seems to "do nothing":
- Check if the user switched sites while an async action was in flight
- The middleware compares `action.meta.arg.siteId` against the current site slug
- This is by design — but race conditions during site switching can lose data

#### Config-Driven Rendering Issues
Routes, schemas, enums, and themes are fetched from the backend per site. If UI elements are missing or wrong:
- Check if the `Config` has loaded (`isLoadingConfigSelector`)
- Check the relevant schema in `Config.dynamicSchemas` (jobs, containers, etc.)
- Check `ContainerSchema.isQueryable` for container visibility issues
- Check `JobSchema.props` for missing/extra form fields
- Check `JobSchema.allowedToEditRoles` for permission-related UI hiding

#### Redux Persist Stale State
Several slices are persisted to localStorage (`sites`, `auth`, `localSettings`, `siteSpecificLocalSettings`, `recipes`, `containerTypes.draftParamVersion`, `paymentTerms.draft`). If stale data survives page refreshes:
- Check `src/store/index.ts` for `persistConfig` and `whitelist`
- Clear localStorage in the browser or check the `transforms` (date serialization)
- The `siteSpecificLocalSettings` slice persists per-site preferences (selected printer, etc.)

#### Formik + Schema Mismatch
Forms are driven by backend schemas (`Schema[]`). If form fields behave unexpectedly:
- Check the `Schema` object for the field: `visibility`, `isEditable`, `isRequired`, `dependsOn`
- Check `useDynamicForm` hook for how schemas map to Formik fields
- Conditional visibility (`visibility.dependsOn`) can hide/show fields based on other field values
- `isEditableOverride` and `isEditableOverrideValueFor` can dynamically change editability

#### AG Grid Issues
- Test IDs use `data-cy` (not `data-testid`) — set via `setupAgTestIds` in `src/index.tsx`
- Grid actions are built via `BuraGridActionButtonsBuilder` (builder pattern)
- Column definitions often come from hooks (e.g., `useJobOutputTable`, `useJobInputTable`)
- AG Grid enterprise features require license — check `LicenseManager.setLicenseKey` in `src/index.tsx`

#### Auth / Token Issues
- MSAL config in `src/auth/authProvider.ts`
- Token refresh: 401 response interceptor calls `acquireTokenSilent()` and retries
- Role parsing: `parseUserRole()` handles both global (`"administrator"`) and site-specific (`"2_director"`) roles
- Permission check: `useBuraUserPermissionGuard(permission)` for component-level, route filtering for page-level

#### i18n / Translation Bugs
- Base translations in `src/i18n/translations/{en-US,hu-HU,ro-RO}.ts`
- Site-specific overrides in `applySiteSpecificTranslations()` in `src/i18n/index.ts`
- Missing translations show the key string — grep for the key in translation files
- Some dynamic keys are constructed at runtime (e.g., `t(\`buraGrid.${item.name}\`)`)

### Key Entry Points for Debugging
| Symptom | Start Here |
|---------|-----------|
| Page not loading / blank | `src/App.tsx` → `useHandleRouting` → `useHandleConfig` |
| API call failing | `src/auth/axios.ts` interceptors → `src/api/<domain>Api.ts` |
| Form field missing/wrong | `Config.dynamicSchemas` → `Schema` type → `useDynamicForm` |
| Redux state not updating | Check `siteIdCheckMiddleware` → slice → action payload |
| Grid column missing | Hook in `src/pages/common/<domain>/` → column def array |
| Notification not appearing | `src/hooks/useNotificationService.tsx` → SignalR connection |
| Print not working | `src/components/printer/ZebraPrinterContext.tsx` → BrowserPrint SDK |
| Scale reading fails | `src/api/scaleApi.ts` → `useBuraScale` hook → scale device config |

### Example: Debugging a Missing Form Field
1. Identify the job subtype and site
2. Check `Config.dynamicSchemas.jobs` for the matching schema by `subType`
3. Look at `schema.props: Schema[]` — is the field present?
4. If present, check `visibility.dependsOn` — is it conditionally hidden?
5. Check `isEditable` / `isEditableOverride` — is it disabled?
6. Check the component: does it use `useDynamicForm` or manual Formik fields?
7. If the schema is correct but the field doesn't render, check the form component's field mapping
