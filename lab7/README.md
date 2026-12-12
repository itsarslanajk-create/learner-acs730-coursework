# Lab 7 – Kubernetes with kind + CI/CD to Kubernetes

## Environment
| Tool | Version |
|---|---|
| kubectl | v1.31.1 |
| kind | v0.24.0 (node v1.31.0) |
| kubeconform | v0.8.0 |

## Evidence
| File | Shows |
|---|---|
| week09-app-response.txt | HTTP 200 from localhost:30080 |
| week09-kubectl-get-all.txt | Deployment, ReplicaSet, 2 pods, NodePort Service |
| week09-scaling.txt | 2/2 -> 4/4 replicas |
| week10-auth-can-i.txt | deployer RBAC answers: yes/no/no/no/no |
| week10-runner-idle.png | self-hosted runner online, idle |
| week10-deploy-green.png | deploy run 48915706128 green |
| week10-deploy-red.png | PR #13 deploy red at rollout status |
| week10-deploy-red.txt | rollout timed out after 120s, exit 1 |
| week10-rollout-undo.txt | rollback to revision 2 (sha-20fb88c61a36) |

## Week 10 timeline
- PR #12 merged -> deploy green (image sha-20fb88c61a36).
- PR #13 broke both probes (/not-a-real-path) -> failed at rollout status after 120s; old pods kept serving.
- Plain `rollout undo` -> revision 3, also broken (each deploy creates 2 revisions: apply, then set image).
- `rollout undo --to-revision=2` as lab7-deployer -> healthy.
- PR #14 restored the probes in git -> deploy green.

## Experiments
### A – ConfigMap LOG_LEVEL info -> debug
- Predicted: running pods see it immediately.
- Saw: info before; info 20s after apply; debug only after rollout restart. Reverted to info.
- Why: The pod only showed debug after I ran `kubectl rollout restart`, because the restart replaced the containers with new ones, and env vars from a ConfigMap are only read when a container starts.

### B – PR touching lab7/, not merged
- Predicted: only lab7-ci runs, on a GitHub-hosted runner.
- Saw: no lab7-deploy run (deploy triggers only on push to main), so that part held. But not only lab7-ci: lab4-ci and Midterm Practice CI also ran, because they have no paths filter and run on every PR. All ran on GitHub-hosted runners.

## Questions
### Q1 Why pin tool versions?
To get repeatable builds and avoid breakage from unreviewed updates.

### Q2 kind on EC2 vs EKS
I chose kind on EC2 because the EKS control plane costs $0.10/hr (about $73/month) before any worker nodes are added, which would blow past the $50 term budget. The main trade-off is that kind is not production grade, but it is fine for the coursework and lab.

### Q3 Label selectors: what a mismatch looks like
The Service has no endpoints and requests fail, even though the pods look healthy.

### Q4 Why a GitHub-hosted runner can't deploy here
The cluster only listens on 127.0.0.1 on the workstation. It is a network reachability problem: GitHub's external machines cannot reach it over the network.

### Q5 Self-hosted runner: risk, mitigations, remaining risk
Untrusted repo code runs on the workstation. This is mitigated by triggering deploys only on push to main, requiring approval for external contributors, using a least-privilege RBAC Role with no delete or secrets access, and removing the runner after the lab. Remaining risk: anyone with write access to main can execute code on the runner, and that code can access anything the runner's OS user and local network can reach, although the pipeline's Kubernetes actions are restricted by RBAC. Who can still run it: repo maintainers or collaborators, approved contributors, and compromised upstream dependencies.
