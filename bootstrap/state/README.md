# Remote state bootstrap

Create the one shared S3 state bucket here before initializing environment
roots. The bucket configuration enables versioning, server-side encryption,
public-access blocking, bucket-owner-enforced ownership, and a policy
requiring TLS. Grant access only to approved deployment roles and operators;
state can contain sensitive values even when OpenTofu marks them sensitive.

The bootstrap Terragrunt unit intentionally does not include the repository
`root.hcl`: it uses local state because the remote bucket does not yet exist.
Protect and back up that state; after bootstrap, you may migrate it to an
independently managed state location. Do not commit credentials or local
state. Supply inputs through `AWS_REGION`, `AWS_ACCOUNT_ID`,
`STATE_BUCKET_NAME`, and `RESOURCE_OWNER` environment variables.

All Terragrunt units use the same S3 backend bucket and derive a distinct key
from their directory path. The shared backend configuration lives in the
repository `root.hcl`; S3 native locking (`use_lockfile = true`) is enabled.
Use OpenTofu 1.10 or later.
