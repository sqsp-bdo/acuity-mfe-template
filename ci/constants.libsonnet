local dsl = import '../buildlib/dsl.libsonnet';
local vars = dsl.vars;
{
  node_image: 'node:jod',
  npm_config_registry: 'https://artifactory.squarespace.net/artifactory/api/npm/npm-all/',
  pnpm_cache_dir: '/drone/src/.pnpm-store',
  build_commit: vars.build.commit,
  build_number: vars.build.number,
  parent_build_number: vars.envars.BUILD_PARENT,
  github_token: { from_secret: 'github_token' },
  datadog_api_key: { from_secret: 'acuity-datadog-api-key' },
  sentry_auth_token: { from_secret: 'sentry_auth_token' },
  production_deploy_branch: 'master',

  acuity_drone_deploy_image: 'artifactory.squarespace.net/acuityscheduling/acuity-drone-deploy:0.0.6',

  target_vars: {
    qa: {
      ACUITY_HOST: std.format('https://%s.acuityscheduling.net', [vars.build.branch]),
      LOCALES: 'en-US',
    },
    prod: {
      ACUITY_HOST: 'https://acuityscheduling.com/',
      LOCALES: 'en-US,pt-BR,it-IT,fr-FR,de-DE,es-419',
    },
  },
}
