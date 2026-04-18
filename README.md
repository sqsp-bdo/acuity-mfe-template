# acuity-mfe-template

GitHub template for new Acuity microfrontends. Includes a working Drone CI pipeline, FEBS build config, Redux store, Sentry error reporting, and SAS deployment — all wired up and ready to go.

## Using this template

Click **Use this template** on GitHub, then follow the steps below.

---

## Setup checklist

### 1. Find and replace placeholder tokens

| Token | Replace with | Example |
|-------|-------------|---------|
| `{{APP_NAME}}` | npm package name / SAS service name | `acuity-post-signup-onboarding` |
| `{{APP_TITLE}}` | Human-readable page title | `Post-Signup Onboarding` |
| `{{APP_DESCRIPTION}}` | One-line description for package.json | `Microfrontend for the Acuity post-signup onboarding wizard` |
| `{{FEATURE_NAME}}` | PascalCase feature name | `PostSignupOnboarding` |
| `{{MOUNT_ID}}` | DOM element ID mounted into by index.tsx | `post-signup-onboarding-container` |
| `{{DEV_PORT}}` | Local dev server port (pick an unused one) | `7342` |
| `{{SENTRY_PROJECT}}` | Sentry project slug | `scheduling-post-signup-onboarding` |

Run this to find all occurrences:
```bash
grep -r "{{" . --include="*.ts" --include="*.tsx" --include="*.js" --include="*.jsonnet" --include="*.libsonnet" --include="*.json" --include="*.html" --include="*.md"
```

### 2. Rename the pipeline file

```bash
mv ci/app.libsonnet ci/<short-name>.libsonnet
# Update the import in .drone.jsonnet to match
```

### 3. Register Drone secrets

New repos don't inherit org-level secrets. All three must be explicitly registered — they're already declared in `.drone.jsonnet` but Drone needs them provisioned for your repo:

- `artifactory_token` — pnpm registry auth
- `sentry_auth_token` — Sentry release creation
- `github_token` — PR buddy / deploy reporter

Ask your infra contact to provision these for the new repo, or follow the internal Drone secrets runbook.

### 4. Register with SAS in the PHP monolith (`sqsp/scheduling-acuity`)

Three files, best done in a separate PR:

**`libs/{{FEATURE_NAME}}/StaticAssets/{{FEATURE_NAME}}StaticAssetService.php`**
```php
<?php
namespace Acuity\{{FEATURE_NAME}}\StaticAssets;
use Acuity\StaticAsset\StaticAssetService;

class {{FEATURE_NAME}}StaticAssetService {
    public function __construct(
        private readonly StaticAssetService $staticAssetService,
    ) {}
    public function get(string $assetName): string {
        return $this->staticAssetService->get($assetName);
    }
}
```

**`libs/Frontsite/Provider.php`** — add:
```php
use Acuity\{{FEATURE_NAME}}\StaticAssets\{{FEATURE_NAME}}StaticAssetService;
// ...
{{FEATURE_NAME}}StaticAssetService::class => fn (FactoryInterface $factory) =>
    new {{FEATURE_NAME}}StaticAssetService($factory->make(StaticAssetService::class, [
        'appName' => '{{APP_NAME}}',
        'developmentAssetRoot' => \{{SCREAMING_SNAKE_APP_NAME}}_DEVELOPMENT_ASSET_ROOT,
    ])),
```

**`libs/config.all.php`** — add:
```php
defineIfNotDefined('{{SCREAMING_SNAKE_APP_NAME}}_DEVELOPMENT_ASSET_ROOT', 'http://localhost:{{DEV_PORT}}');
```

### 5. Verify CDN deployment after first prod merge

```bash
curl https://acuity-static-asset-varnish-cache-acuity-prod-02.svc.prod-02-us-west-2.acuityscheduling.net/api/v1/static-asset-registry/manifests/{{APP_NAME}}/main-latest
```

Should return JSON with `assets` map. Assets resolve at runtime via `StaticAssetService->get('main.en-US.js')` to `https://assets.squarespace.com/{{APP_NAME}}/main.en-US.<hash>.js`.

---

## Common pitfalls

| Symptom | Cause | Fix |
|---------|-------|-----|
| `pnpm: 401 Unauthorized` | Missing Artifactory auth | Verify `.npmrc` has `_authToken` line + secret provisioned |
| `SyntaxError: Unexpected token` on `import type` | Missing `babel.config.js` | File is included — check it wasn't accidentally deleted |
| `Can't resolve '/drone/src/public/index.html'` | Missing `public/` | File is included — check it wasn't accidentally deleted |
| `no translations found for locale` | Missing `translations/` | File is included — check it wasn't accidentally deleted |
| Jest exit code 1 with no tests | Missing flag | `--passWithNoTests` is in `package.json` — don't remove it |
| Sentry release 401 | Secret not provisioned | Register `sentry_auth_token` for this repo in Drone |
| `{{APP_NAME}}` still in source | Forgot to find/replace | Run the grep command in step 1 |
