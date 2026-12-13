# AWS OpenTofu configuration-driven IaC

Environment folders contain Terragrunt entry points and JSON resource
definitions. The VM stack module creates the configured AWS network and VMs.

```text
iac/
├── root.hcl
├── configs/
│   ├── templates/vm_templates.json
│   └── scripts/{linux,windows}/
├── environments/
│   └── dev/infrastructure/
│       └── vms/
├── modules/
│   └── vm-stack/
└── bootstrap/state/
```

Each environment/service folder is a Terragrunt unit with an independent S3
state key. The shared `root.hcl` configures the S3 backend, provider, and
common defaults. Resource JSON selects a named variant from the VM profile
catalog; network settings live in the VM unit's `terragrunt.hcl`. The VM unit
manages the network and VM together in one state. The bootstrap unit
creates the separate S3 bucket used for OpenTofu state.

The Terragrunt unit calls `modules/vm-stack/` directly. Its network and EC2
resources are defined together; there are no wrapper modules or separate
provider implementation folders.

The JSON is data, not executable infrastructure code. Only resource fields and
variants explicitly supported by the modules can be deployed. Review module
and template changes together.

EC2 instances and their root volumes receive `Environment`, `Roles`, `OSType`,
and generated `Name` tags, plus shared `ManagedBy`/`IaC` defaults.
`Environment` comes from the Terragrunt unit; `OSType` is `linux` or
`windows`.

AWS resources with a `Name` attribute/tag use the environment prefix. VM names
are formed as `<ENV><InternalType><two-digit-instance-number>`, for example
`DEVTOMCAT02`. S3 bucket names use the lowercase environment prefix required
by AWS, followed by a generated unique suffix.

## Backend and bootstrap

Bootstrap the shared S3 state bucket once from `bootstrap/state`. The
bootstrap Terragrunt unit uses local state (no remote backend) and reads its
inputs from shell environment variables:

```sh
export AWS_REGION=us-east-2
export AWS_ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text --region "$AWS_REGION")"
export STATE_BUCKET_NAME="REPLACE_WITH_GLOBALLY_UNIQUE_BUCKET_NAME"
export RESOURCE_OWNER="YOUR_TEAM"

cd bootstrap/state
terragrunt init
terragrunt plan
```

Review the plan, then run `terragrunt apply` to create only the state bucket.
Protect and back up the bootstrap's initial local state. After bucket
creation, set `TF_STATE_BUCKET` to the same bucket name for environment units.
`TF_STATE_BUCKET` is an environment variable naming the existing S3 state
bucket; it does not rename or migrate that bucket.

Set `TF_STATE_BUCKET` and `AWS_REGION` in the execution environment and
configure AWS credentials through an approved AWS profile or role. Each
Terragrunt unit derives its own S3 key from its path under `environments/`.
The dev VPC contains a private subnet and a separate public subnet for VMs
requiring direct SSH. SSH ingress is restricted to
`SSH_SOURCE_CIDR` (`/32`), the local system's public IP; the public IPv4 address is billable. There
is no NAT gateway. Private SSM endpoints remain disabled.

Before planning the VM unit, set the local system's current public egress IP:

```sh
export SSH_SOURCE_CIDR="$(curl -4fsS https://checkip.amazonaws.com)/32"
cd environments/dev/infrastructure/vms
terragrunt init
terragrunt plan
```

Review the CIDRs for overlap and the SSH source IP, then review the combined
network and VM plan before applying.
The VM unit reads the public key from the persistent workspace `.ssh`
directory using the `ssh_key_name` in that environment's VM JSON. For the dev
example (`ssh-key-dev`), generate the pair once:

```sh
mkdir -p /workspaces/projects/.ssh
chmod 700 /workspaces/projects/.ssh
ssh-keygen -t ed25519 -f /workspaces/projects/.ssh/ssh-key-dev
```

The private key stays outside this repository and is never placed in state.
For another environment, choose its own `ssh_key_name` and matching key
filename. The VM unit registers the public key in EC2; destroying that unit
removes the AWS key-pair registration but leaves the local key files intact.
Point Remote-SSH `IdentityFile` at the matching private key. Use the `ubuntu`
SSH user with the Ubuntu AMI. Recheck
`SSH_SOURCE_CIDR` whenever the local system's public IP changes.

The sample template uses a small `t3.micro` and an 8 GB root disk as a
development-sized starting point, not production sizing or a guarantee of
free usage. Windows licensing, region, runtime, EBS, networking, and other
AWS charges can still consume credits. Check current AWS pricing and set up
an AWS Budget alert before applying. The VM catalog currently has
`t3-micro-al2023` and `t3-micro-ubuntu2404` templates. Templates define
`server_type`, `internal_type`, roles, and compute settings.
Environment JSON selects a template variant, instance numbers, and
environment-specific launch settings such as the region-specific AMI ID. Do
not commit credentials, OpenTofu state, or secrets. Commit OpenTofu provider
lock files. Both Terragrunt and OpenTofu must be installed.
