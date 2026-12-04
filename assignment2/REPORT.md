# Assignment 2 - Configuration management: converge vs golden AMI

## Introduction

In this assignment I built one web server end state two ways. First, Terraform creates bare Amazon Linux instances and an Ansible role configures them after boot, both locally and as a step in the GitHub Actions pipeline. Second, Packer runs the same role once at build time and saves the result as a golden AMI, so new instances need no configuration at launch. I measured both from launch to the first HTTP 200 and compared them with my own numbers.

## Dynamic inventory (Task 1)

ansible/inventory/assignment2.aws_ec2.yml uses the amazon.aws.aws_ec2 plugin (enabled in ansible.cfg) to ask AWS at the start of every run for running instances tagged Assignment=assignment2. Terraform sets that tag through default_tags and Role=web on the instances; keyed_groups turns Role=web into the group role_web. Hosts are named by instance id and reached at their public IP through compose, so no instance id or IP address is written anywhere in the repository (evidence/inventory-graph.txt).

## The role (Task 2)

The configuration is the role ansible/roles/webserver, created with ansible-galaxy init and keeping its generated layout. defaults/main.yml holds every adjustable value (user, directory, port, title, build_tag) at the lowest precedence so Packer can override build_tag. templates/ has two Jinja2 templates that render values from those defaults and from gathered facts: the landing page and the systemd unit. handlers/main.yml restarts the service only when the unit file changes, and tasks/main.yml uses fully-qualified modules with YAML-dict arguments. site.yml is a thin play that applies the role (evidence/role-tree.txt, evidence/template-rendered.txt).

## Idempotency (Task 3)

Two consecutive runs against the already-configured hosts, with nothing edited between them, both reported changed=0 and failed=0 on every host (evidence/idempotency-run1.txt, idempotency-run2.txt). It holds because every task uses a module that checks the current state first: dnf with state present, user and file modules, templates that only write when the rendered bytes differ, systemd with state started, and the restart is a handler rather than a task.

## Pipeline integration and connection method (Task 4)

.github/workflows/assignment2-deploy.yml runs terraform apply and then, in the very next step, the Ansible converge, with no manual step between them (evidence/pipeline-run.png).

**Connection method: Option B, an ephemeral per-run key pair.** Each run generates a fresh ed25519 key on the runner, imports only the public half as a2-gha-<run id>, and passes the runner's own public IP as a /32 to Terraform, so port 22 is open only to that one machine for that run. A cleanup step with if: always() deletes the key pair even if an earlier step failed, and the private key disappears with the runner. I chose it because no key is ever stored, so there is nothing long-lived to leak, and SSH is limited to a single /32; Terraform's validation on ssh_cidr refuses anything that is not a /32, so 0.0.0.0/0 cannot be passed by mistake. The workflow also destroys what it built, so nothing is left running after a run.

## Golden AMI (Task 5)

packer/web.pkr.hcl builds the AMI from the same role, overriding only build_tag=golden-ami, and adds a static baked.html that only the image contains. packer validate passes and the build created ami-016a1989081822c61 in 5 min 36 s (evidence/packer-build.txt, ami-describe.json, golden-ami.png). Packer's temporary port-22 rule was limited to my workstation's /32 and its key pair and security group were deleted after the build.

## Boot-time comparison (Task 6)

Both numbers use the same script and the same clock: start when the launch command is issued, stop at the first HTTP 200 from the instance (written above each number in the evidence files).

| Path | Seconds |
| --- | --- |
| Converge on boot (Terraform + Ansible) | 244 |
| Golden AMI | 24 |

On the converge path the time goes to waiting for the instance to boot and accept SSH, then to Ansible doing the actual work on a bare machine. The golden AMI only has to boot: the service starts from the image. The 244 seconds was timed by hand, so it also includes the gaps between my commands; the same converge step took 55 seconds inside the pipeline, which is the fairer figure for the configuration itself. The golden instance served Build: golden-ami and baked.html, so it really came from the image.

## Comparison: dozens of deploys a day vs once a month (Task 7)

The golden AMI does not remove the configuration work, it moves it: the same role ran once at build time (5 min 36 s) instead of at every launch.

For a team that deploys dozens of times a day I recommend converging with Ansible. Each change is one playbook run against the running servers, and baking and rolling out a new image for every change would add a 5-6 minute build to every deploy. Idempotency makes it safe to run the same playbook that often.

For a team that deploys once a month I recommend the golden AMI. The build cost is paid once a month, and every launch and every scale-out is ready in about 24 seconds instead of minutes, with no dependency on package mirrors at boot. The cost is keeping the image current: it is frozen at build time, so it needs rebuilding on a schedule to pick up patches.

## Cleanup (Task 8)

The workstation's servers were destroyed, the workstation key pair was deleted from AWS and from disk, the pipeline destroyed its own servers and deleted its per-run key, and the golden AMI was deregistered and its snapshot snap-067a730f7f8b57255 deleted. I read the snapshot id from the AMI before deregistering, because once the AMI is gone nothing links them. cleanup-check.sh lists only the workstation (evidence/teardown.txt).

## Conclusion

For a typical web service I would adopt converge only: one role is the single definition of the server, there are no images to build and keep patched, and the pipeline already runs it right after every apply. I learned that a dynamic inventory finds servers by tag so there is no host list to keep in sync, that idempotency comes from modules that check state and handlers that restart only on change, and that a per-run key deleted with if: always() leaves nothing to leak. Next time I would check YAML indentation early, since dash-space and indentation mistakes cost the most debugging time; measure converge-on-boot inside the pipeline so manual gaps do not inflate it; and if I used golden AMIs, rebuild them on a schedule so they do not go stale.
