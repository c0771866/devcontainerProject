output "instances" {
  description = "Created instances grouped by server key and instance number."
  value = {
    for server in var.servers : server.key => {
      for instance_number in server.instances :
      tostring(instance_number) => {
        id = aws_instance.this["${server.key}-${instance_number}"].id
        public_ip = aws_instance.this[
          "${server.key}-${instance_number}"
        ].public_ip
        private_ip = aws_instance.this[
          "${server.key}-${instance_number}"
        ].private_ip
      }
    }
  }
}
