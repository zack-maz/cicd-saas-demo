# CI/CD demo: the SaaS path

**Build once · promote by version · record every deploy.**

A working, clickable version of the pilot-to-production pipeline for the **SaaS** bucket
(we run it, we push the release). Merge a code change and watch it travel:

```
merge to main ──► pilot-ci: test, build ONE image, package ONE chart (GHCR)
                     │
                     └─► deploy-bot opens "Promote staging to 0.0.0-<sha>"  (one-line PR)
                            validate passes ──► auto-merge ──► env-deploy: staging
                                                                 upgrade, auto-rollback, helm test,
                                                                 line in deploy-log.csv
Actions ► env-promote-production ──► "Promote production to 0.0.0-<sha>"  (same chart, same digest)
                            code owner approves ──► merge ──► env-deploy: production ──► deploy log
```

## Try it

1. Change something in `acme-pilot/` (say, the response in `src/server.py`), open a PR, merge it.
2. **Actions → pilot-ci**: tests, one image, one chart. The run summary shows the digest.
3. **Pull requests**: deploy-bot's staging PR. One line changes in `env-acme/staging/version.yaml`.
   It merges itself once `validate` passes.
4. **Actions → env-deploy**: deploys staging. The summary shows `helm history`, the running
   image (`…@sha256:…`) and the app's answer.
5. **Actions → env-promote-production → Run workflow.** It refuses unless the last staging deploy
   of that exact chart and digest is `ok`, then opens the production PR with that log line as evidence.
6. Approve and merge it (you're the code owner for `env-acme/production/`). Production deploys the
   **same digest** staging tested.
7. **Branch `deploy-log` → `deploy-log.csv`**: `time,client,env,chart,digest,approver,result,run`.

Rollback drills are in [`env-acme/RUNBOOK.md`](env-acme/RUNBOOK.md).

## What's in here

In real use these are three repos. Here they're three folders so you can see everything at once;
the workflow file prefix says which repo each belongs to.

| Folder / file | Real repo | What it is |
|---|---|---|
| `.github/workflows/tpl-*.yml`, `deploy-templates/scripts/` | `deploy-templates` (deploy team) | The shared steps. Pilots and env repos call these, pinned by commit SHA. |
| `acme-pilot/`, `.github/workflows/pilot-ci.yml` | `acme-pilot` (pilot team) | The app, Dockerfile, Helm chart, and a CI file with no build steps of its own. |
| `env-acme/`, `.github/workflows/env-*.yml`, `.github/CODEOWNERS` | `env-acme` (one per client) | What each environment runs (`version.yaml`), its settings (`values.yaml`), the gate, the log. |

Guard rails set on this repo:
- Ruleset on `main`: pull request required, required check `validate` (from GitHub Actions),
  Code Owner review, 0 general approvals, squash only, no force-push. Staging PRs merge on green;
  production PRs wait for the code owner.
- Ruleset on `deploy-log`: no force-push, no deletion.
- A GitHub App (deploy-bot) opens the promotion PRs. A PR opened with the built-in token would
  never run `validate`, and you can't approve your own PR, so the bot is what makes the gate work.

## What's real and what's stood in

| Real | Stood in for the demo |
|---|---|
| Tests, image build, chart package, push to GHCR | — |
| Promotion PRs, required check, auto-merge, Code Owner gate | One person plays engineer and approver |
| Deploy by digest, `helm upgrade` with automatic rollback, `helm test` | **The cluster.** Each deploy job creates a throwaway [kind](https://kind.sigs.k8s.io) cluster, installs what the environment ran *before* the merge, then upgrades. Nothing keeps running after the job. |
| Deploy log on its own branch, approver looked up from the PR | Pull secret and app secret are created by the job (a real platform provides them) |

To point it at IBM Cloud: set `target: cluster` in `env-deploy.yml` and fill in
"Log in to the cluster" in `tpl-deploy.yml` (IKS or OpenShift; how CI authenticates without
long-lived keys is still an open item).

Not covered yet: the self-hosted buckets (client pull with Flux, air-gapped with Zarf), SBOM and
signed provenance.
