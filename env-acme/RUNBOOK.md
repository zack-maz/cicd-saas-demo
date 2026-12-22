# env-acme runbook

Everything here happens through pull requests. If it isn't in the pipeline, it didn't happen.

## Deploy to staging
Nothing to do. Every merge that changes `acme-pilot/` builds one release and deploy-bot opens a PR
bumping `staging/version.yaml`. It auto-merges once `validate` passes (pin well formed, image exists,
chart renders); the merge deploys and runs `helm test`.

## Deploy to production
1. Actions → **env-promote-production** → Run workflow.
   It refuses unless the last staging deploy in the log is an `ok` deploy of what staging pins.
2. It opens a PR copying staging's `chart` and `digest` into `production/version.yaml`,
   with the staging deploy-log line in the body.
3. The code owner reviews the one-line diff and approves.
4. Merge. The deploy job upgrades with automatic rollback and appends to the log.

## Roll back
- **Failed upgrade**: nothing to do. Pods not ready in time → Helm restores the previous release;
  the log says `rolled-back`; the environment never changed.
- **Problem found later**: open the last production promotion PR → **Revert** → approve → merge.
  The previous version is pinned again and redeployed.

## Redeploy without changing the version
Actions → **env-deploy** → Run workflow → pick the environment.

## Where's the record?
Branch `deploy-log`, file `deploy-log.csv`: `time,client,env,chart,digest,approver,result,run`.
Git history of `main` shows who promoted what, when, and who approved.

## Drills
| Drill | How | Pass |
|---|---|---|
| Rollback drill | PR adding `broken: true` to `staging/values.yaml`; merge it. Then revert that PR. | Deploy job shows the upgrade failing and Helm restoring the previous revision; log says `rolled-back`. |
| Rollback by revert | After two production promotions, revert the latest one. | Production pins and runs the previous digest again. |
| Rebuild test | Pick a production line from the log; find commit, digest, values. | Under 10 minutes. |

## Database migrations
Only backward-compatible changes, or rollback can't work. Run them as a Helm pre-upgrade hook.
