# VPC Traffic Flow and Security

> 📚 **NextWork learning project.** This is a practice project I built while working through NextWork's [VPC Traffic Flow and Security](https://nextwork.ai/projects/fe5ed473-5874-57e1-a58f-d9b3d652330c) guide. It is part of my **Learning** portfolio and is fully separate from my production projects.

**Category:** Learning › Cloud & AWS Networking  
**Status:** ✅ Completed

## Overview

Part 2 of the VPC series adds the traffic controls. A route table sends internet-bound traffic to the IGW. A stateful security group allows HTTP at the resource level. A stateless network ACL guards the subnet boundary.

## Summary

Deployed for real on AWS: the public route table (0.0.0.0/0 → IGW), the web security group (HTTP 80) and a custom network ACL. 8/8 checks passed against the live account, then everything was torn down.

The checks behind this are in [`docs/verification.txt`](docs/verification.txt).

## Skills & tools

Amazon VPC, Subnets, CIDR, Terraform, Infrastructure as Code, boto3, moto (AWS mock), Route tables, Security groups, Network ACLs

## What I built

- `main.tf`: Part 1 resources, plus a public route table and association, a security group (HTTP in, all out), and a custom NACL.
- `checks.py`: verifies the default route goes to the IGW, the SG has the HTTP rule, and the custom NACL is associated.

## How to run

```bash
pip install -r requirements-dev.txt   # moto (local AWS mock) + boto3
./local-test.sh                       # terraform apply against the mock, run checks.py, then destroy

# Real AWS (costs money; use your own IAM user/profile):
terraform init && terraform apply      # mock_endpoint defaults to "" = real AWS
terraform destroy                      # clean up when done
```

## Verification

I ran the verification command on 2026-12-02. The full output is in [`docs/verification.txt`](docs/verification.txt).

```bash
PATH=/workspace/nextwork-portfolio/.venv/bin:$PATH TF_PLUGIN_CACHE_DIR=/workspace/nextwork-portfolio/tf-plugin-cache ./local-test.sh
```

## Notes

- **Security groups vs NACLs:** SGs are stateful, allow-only, and attach to ENIs. NACLs are stateless, ordered allow/deny rules, and attach to subnets.
- A custom NACL denies everything by default. The console wizard adds allow-all rules, and I mirrored that here.

## Real AWS deployment (2026-12-02)

I deployed this project to a real, dedicated AWS learning account (us-east-1, kept separate from everything else I run), checked it, captured the output, and tore it all down right after. Every resource carried the tag `Project=nextwork-vpc-traffic-flow-and-security` so I could prove nothing was left behind.

How I ran it: `./real-aws-run.sh` (in this repo) does `terraform init/apply` with my AWS profile, runs `checks.py` against the real account, runs `real-extra.sh` for the live tests, and then always runs `terraform destroy`, even if a step fails.

**Evidence** (excerpt; the full, sanitized transcript is in [`docs/aws-real-run.txt`](docs/aws-real-run.txt), with the account ID redacted):

```text
$ python3 checks.py   (against the real account)
ALL 8 CHECKS PASSED
```

### Teardown

Resources were up from 19:19 to 19:20 CST on 2026-12-02, then destroyed and verified gone:

```text
=== TEARDOWN 2026-12-02 19:20 CST ===
$ terraform destroy -auto-approve -input=false -no-color -var project_tag=nextwork-vpc-traffic-flow-and-security
Destroy complete! Resources: 7 destroyed.
$ terraform state list   (should be empty)
$ aws resourcegroupstaggingapi get-resources --tag-filters Key=Project,Values=nextwork-vpc-traffic-flow-and-security
```

### Cost

Estimated cost of the real run: **$0.00 (route tables, security groups and NACLs are free)**. The account has a $50/month budget with email alerts at $5, $20 and $40, and the whole AWS series is logged in a private spend ledger.

---

Original project: <https://nextwork.ai/projects/fe5ed473-5874-57e1-a58f-d9b3d652330c> · Part of my NextWork Learning portfolio ([hub](https://github.com/SFitz911/nextwork-portfolio)).
