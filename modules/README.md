# VM stack

`vm-stack/` is the OpenTofu root module called by the VM Terragrunt unit. It
contains the network and VM resources together. Keep environment-specific
values in the environment Terragrunt unit and its JSON configuration.
