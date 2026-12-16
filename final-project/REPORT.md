# ACS730 Final Project Report

## Demo video
https://drive.google.com/file/d/1Tc43ZpWBcUNLeEnInWHlOjGo9mp4d-4H/view?usp=drive_link

## Architecture overview

```
Browser ──HTTP──▶ Frontend VM (nginx)            AWS, VPC 10.51.0.0/16, dev
                  │  provisioned by Terraform (module + dev/prod roots, S3 state)
                  │  configured by Ansible (role: frontend)
                  │  /api/ proxied ──▶ workstation public IP :30080 (SG: VM /32 only)
                  ▼
           kind cluster "final" on the workstation
                  Service final-api (NodePort 30080) ──▶ 2 pods final-api (Flask)

Pipeline (.github/workflows/final-project.yml)
  PR:    tfsec (required) + validate        GitHub-hosted, no credentials
  merge: deploy on self-hosted runner       LabRole instance profile, no secrets
         terraform apply → build → kind load → rollout → Ansible → end-to-end test
Monitoring: CloudWatch StatusCheckFailed (60 s) + CPUUtilization (300 s), in Terraform
```

When I open the application by typing the public IP of the frontend VM in my browser, the browser connects to the frontend VM running nginx, which serves the webpage and forwards API requests to the workstation's public IP on port 30080. The request then reaches the Kubernetes cluster running on the workstation, where the Service routes it to either of the two API pods, and the returned JSON is displayed on the web page. Terraform provisioned the infrastructure, network and monitoring alarms, Ansible configured nginx and the frontend, and Kubernetes manages the API deployment. When I open a pull request, GitHub Actions runs validation and the required tfsec security check, and the merge is only allowed if they pass; after the change is merged to main, the pipeline deploys through the self-hosted runner in sequence: first Terraform, then the Kubernetes API deployment, then the Ansible configuration, and finally an end-to-end test.

## Design decision defended

I chose to use the EC2 instance profile for AWS authentication on the self-hosted runner instead of storing temporary session credentials in GitHub secrets. This eliminates the need to store, expose or manually refresh AWS credentials in GitHub, and AWS handles the credential rotation automatically. In my experience, CI failures happened before because of expired session credentials, so using the instance profile also made the deployment process more reliable. The trade-off is that the role behind the instance profile, LabRole, has a broad permission scope and does not expire while the instance runs, which could increase the blast radius if someone compromises the runner or can merge changes into the main branch. Temporary credentials, on the other hand, would have limited exposure through expiration. I mitigated this risk by restricting deployments to pushes to the protected main branch, by requiring pull requests and the required tfsec check before any merge, and by using a least-privilege Kubernetes service account. In a production environment I would prefer GitHub OIDC federation with short-lived credentials for narrowly scoped IAM roles.

## What I would do differently

1. I used the workstation's public IP to connect the frontend VM to the Kubernetes API, with a security group rule restricting access to the VM's IP address. While this was a practical solution given the separate VPCs and lab constraints, the communication still uses HTTP over the internet. I would use VPC peering or a shared VPC with private IP connectivity and implement TLS encryption. This would also reduce the dependency on changing public IP addresses.

2. The 8 GB disk limitation caused capacity issues during the first deployment and made me realise the importance of considering capacity before deployment. I would define disk capacity upfront and provision sufficient storage based on workload needs. I would also include capacity monitoring to identify potential resource constraints before they affect deployments.

3. I would introduce a manual approval gate for production. Currently only the dev environment deploys automatically on merge; the prod environment is validated on every pull request but never applied. Although the pipeline performs validation and security checks, automatically applying production changes without explicit approval would create unnecessary operational risk. I would add a separate prod deployment stage that runs only after dev succeeds and requires authorised approval before applying production infrastructure or application changes, using a GitHub Environment with required reviewers as I did in Assignment 1.

## Course retrospective

The concept I want to go deeper on is Ansible and configuration management. Although I used it to configure nginx and deploy the frontend, I would like to gain a deeper understanding of how reusable playbooks, roles, variables and inventory management work for complex environments. My next step is to build a reusable Ansible role that configures multiple services consistently and supports repeatable deployments across dev and prod environments.
