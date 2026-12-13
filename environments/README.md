# Environments

Create a directory per environment and infrastructure unit, such as
`<environment>/infrastructure/vms/`. That unit's `terragrunt.hcl` configures
network settings and selects the VM resource JSON. Keep account, network, and
AMI values specific to the environment.

The shared root derives each unit's S3 state key from its relative directory
path. Do not edit the backend settings independently in each unit.
