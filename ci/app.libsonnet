// Rename this file to match your app, e.g. ci/pso.libsonnet
// Update APP_NAME and SENTRY_PROJECT below, then import from .drone.jsonnet

local dsl = import '../buildlib/dsl.libsonnet';
local const = dsl.const;
local secrets = dsl.secrets;
local stages = dsl.stages;
local steps = dsl.steps;
local trigger = dsl.trigger;
local vars = dsl.vars;
local when = dsl.when;

local constants = import './constants.libsonnet';

// ┌─────────────────────────────────────────────┐
// │  Replace these two values for your app       │
// └─────────────────────────────────────────────┘
local APP_NAME = '{{APP_NAME}}';          // must match webpack projectName + PHP appName
local SENTRY_PROJECT = '{{SENTRY_PROJECT}}';  // e.g. 'scheduling-post-signup-onboarding'

{
  BUILD:: 'Building ' + APP_NAME,
  PREPARE_STEP:: 'Prepare Frontend',
  LINT_STEP:: 'Lint Frontend',
  UNIT_TEST_STEP:: 'Run Unit Tests',
  BUILD_STEP(target_env):: std.format('Build:%s', [target_env]),
  SAS_UPLOAD_STEP(target_env):: std.format('Sync SAS:%s', [target_env]),
  SENTRY_RELEASE_STEP(target_env):: std.format('Sentry Release:%s', [target_env]),
  I18N_EXTRACT_STEP:: 'i18n Extract',
  ROLLBACK_STEP:: 'Rollback SAS',

  setup_pnpm:: 'corepack enable && corepack prepare pnpm@10.8.1 --activate && pnpm config set store-dir ' + constants.pnpm_cache_dir,

  deploy_env(target='qa'):: {
    ACUITY_HOST: constants.target_vars[target].ACUITY_HOST,
    LOCALES: constants.target_vars[target].LOCALES,
    STATIC_ASSET_SYSTEM_VERSION: (if target == 'prod' then constants.production_deploy_branch + '-' else '') + constants.build_commit + '-' + constants.build_number,
    STATIC_ASSET_SYSTEM_ROLLBACK_VERSION: (if target == 'prod' then constants.production_deploy_branch + '-' else '') + constants.build_commit + '-' + constants.parent_build_number,
  },

  Build: stages.new(
    name=self.BUILD,
    trigger=(trigger.when_event_in(['push'])),
    clone=stages.options.clone_depth(25),
    steps=[
      self.prepare,
      self.lint,
      self.test,
    ],
  ),

  prepare:: steps.new(
    name=self.PREPARE_STEP,
    image=constants.node_image,
    pull='always',
    environment={
      NPM_CONFIG_REGISTRY: constants.npm_config_registry,
      ARTIFACTORY_TOKEN: { from_secret: 'artifactory_token' },
    },
    commands=[
      self.setup_pnpm,
      'pnpm i',
    ],
  ),

  lint:: steps.new(
    name=self.LINT_STEP,
    image=constants.node_image,
    pull='always',
    depends_on=[self.PREPARE_STEP],
    environment={
      NPM_CONFIG_REGISTRY: constants.npm_config_registry,
      ARTIFACTORY_TOKEN: { from_secret: 'artifactory_token' },
    },
    commands=[
      self.setup_pnpm,
      'pnpm run lint',
    ],
  ),

  test:: steps.new(
    name=self.UNIT_TEST_STEP,
    image=constants.node_image,
    pull='always',
    depends_on=[self.PREPARE_STEP],
    environment={
      NPM_CONFIG_REGISTRY: constants.npm_config_registry,
      ARTIFACTORY_TOKEN: { from_secret: 'artifactory_token' },
    },
    commands=[
      self.setup_pnpm,
      'pnpm run test:unit',
    ],
  ),

  Deploy_QA: stages.new(
    name='deploy_qa',
    depends_on=[self.BUILD],
    workspace_path='/var/www/html',
    clone=stages.options.clone_depth(25),
    trigger=trigger.when_on_branch(['qa*']) + trigger.when_event_in(const.event.push),
    steps=[
      self.prepare,
      self.build_env('qa'),
      self.sync_sas('qa'),
      self.sentry_release('qa'),
    ],
  ),

  Deploy_Prod: stages.new(
    name='deploy_prod',
    depends_on=[self.BUILD],
    clone=stages.options.clone_depth(25),
    trigger=trigger.when_on_branch(['master']) + trigger.when_event_in(const.event.push),
    steps=[
      self.prepare,
      self.build_env('prod'),
      self.sync_sas('prod'),
      self.sentry_release('prod'),
      self.report_datadog_deploy(
        name='Report Deploy Metrics to Datadog',
        when=when.status_success(),
        depends_on=[self.SAS_UPLOAD_STEP('prod')],
      ) + steps.options.failure_ignore(),
    ],
  ),

  build_env(target_environment):: steps.new(
    name=self.BUILD_STEP(target_environment),
    image=constants.node_image,
    depends_on=[self.PREPARE_STEP],
    commands=[
      self.setup_pnpm,
      'pnpm run build:production',
    ],
  ),

  sync_sas(target_environment):: steps.new(
    name=self.SAS_UPLOAD_STEP(target_environment),
    pull='always',
    depends_on=[self.BUILD_STEP(target_environment)],
    image='squarespace/static-asset-cli:latest',
    environment={
      STATIC_ASSET_SYSTEM_GCS_AUTH: { from_secret: 'static_asset_system_gcs_auth' },
    },
    commands=
    std.map(
      function(locale)
        std.format('/bin/static-asset-cli upload ./dist/manifest.%s.json --service %s --version %s;', [locale, APP_NAME, self.deploy_env(target_environment).STATIC_ASSET_SYSTEM_VERSION]),
      std.split(self.deploy_env(target_environment).LOCALES, ',')
    ) +
    [
      std.format(
        '/bin/static-asset-cli tag prod-all --service %s --version %s --tag %s-latest;',
        [APP_NAME, self.deploy_env(target_environment).STATIC_ASSET_SYSTEM_VERSION, if vars.build.branch == 'master' then 'main' else vars.build.branch]
      ),
    ],
  ),

  sentry_release(target_environment):: steps.new(
    name=self.SENTRY_RELEASE_STEP(target_environment),
    image=constants.node_image,
    pull='always',
    depends_on=[self.SAS_UPLOAD_STEP(target_environment)],
    environment={
      SENTRY_ORG: 'squarespace',
      SENTRY_PROJECT: SENTRY_PROJECT,
      SENTRY_AUTH_TOKEN: constants.sentry_auth_token,
    },
    commands=[
      self.setup_pnpm,
      'pnpm add @sentry/cli --save-dev',
      'pnpm install --frozen-lockfile',
      'pnpm exec sentry-cli releases new $DRONE_BUILD_NUMBER',
      'pnpm exec sentry-cli releases set-commits $DRONE_BUILD_NUMBER --auto --ignore-missing',
      'pnpm exec sentry-cli releases files $DRONE_BUILD_NUMBER upload-sourcemaps dist/ --ext js --ext map --ext css',
      'pnpm exec sentry-cli releases finalize $DRONE_BUILD_NUMBER',
    ],
  ),

  Rollback: stages.new(
    name=self.ROLLBACK_STEP,
    clone=stages.options.clone_disable(true),
    trigger=trigger.when_event_in(const.event.rollback),
    steps=[self.rollback_sas()],
  ),

  rollback_sas():: steps.new(
    name='rollback static asset system',
    image='squarespace/static-asset-cli:latest',
    environment=self.deploy_env('prod') {
      STATIC_ASSET_SYSTEM_GCS_AUTH: { from_secret: 'static_asset_system_gcs_auth' },
    },
    commands=[
      std.format(
        '/bin/static-asset-cli tag prod-all --service %s --version %s --tag %s-latest;',
        [APP_NAME, self.deploy_env('prod').STATIC_ASSET_SYSTEM_ROLLBACK_VERSION, constants.production_deploy_branch]
      ),
    ],
  ),

  report_datadog_deploy(name, when={}, depends_on=[]):: steps.new(
    name=name,
    image=constants.acuity_drone_deploy_image,
    when=when,
    depends_on=depends_on,
    settings={
      action: 'deploy-reporter',
      github_token: constants.github_token,
      datadog_api_key: constants.datadog_api_key,
    },
  ),

  I18N_Extract: stages.new(
    name='I18n Extract',
    clone=stages.options.clone_depth(25),
    trigger=trigger.when_on_branch(['master']) + trigger.when_event_in(const.event.push),
    steps=[
      self.prepare,
      self.build_env('prod'),
      self.i18n_extract('prod'),
    ],
  ),

  i18n_extract(target_environment):: steps.new(
    name=self.I18N_EXTRACT_STEP,
    image=constants.node_image,
    depends_on=[self.BUILD_STEP(target_environment)],
    failure='ignore',
    commands=[
      self.setup_pnpm,
      'pnpm install --frozen-lockfile',
      'bash ./scripts/i18nExtract.sh',
    ],
  ),
}
