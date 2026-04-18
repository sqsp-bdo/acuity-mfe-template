local dsl = import 'buildlib/dsl.libsonnet';
local stages = dsl.stages;
local trigger = dsl.trigger;
local steps = dsl.steps;
local when = dsl.when;
local secrets = dsl.secrets;

local constants = import './ci/constants.libsonnet';
local app = import './ci/app.libsonnet';  // rename to match your ci/<name>.libsonnet

[
  app.Build,
  app.Deploy_QA,
  app.Deploy_Prod,
  app.I18N_Extract,
  app.Rollback,
  secrets.new(
    name='svc_access_token',
    get_path='internal/gcp_service_account',
    get_name='vc-sizebot@sizebot-corp-001.iam.gserviceaccount.com'
  ),
  stages.new(
    name='push pipeline',
    trigger=(trigger.when_event_in(['push'])),
    steps=[
      steps.new(
        name='pr-buddy_workload_identity',
        image='plugins/drone-workload-identity-authentication',
        volumes=(steps.options.volume(name='gcloud-config', path='/root/.config/gcloud')),
        settings={ project: 'sizebot-corp-001', service_account: 'svc-sizebot@sizebot-corp-001.iam.gserviceaccount.com' },
        settings_secrets={ token: 'svc_access_token' },
      ),
    ],
  ),
  secrets.new(
    name='github_token',
    get_path='internal/github',
    get_name='token',
  ),
  secrets.new(
    name='artifactory_token',
    get_path='internal/artifactory',
    get_name='token',
  ),
  secrets.new(
    name='sentry_auth_token',
    get_path='internal/sentry',
    get_name='token',
  ),
]
