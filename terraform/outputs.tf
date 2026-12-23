output "alb_public_ip" {
  value = yandex_alb_load_balancer.web_alb.listener[0].endpoint[0].address[0].external_ipv4_address[0].address
}

output "bastion_public_ip" {
  value = yandex_compute_instance.bastion.network_interface.0.nat_ip_address
}

output "zabbix_public_ip" {
  value = yandex_compute_instance.zabbix.network_interface.0.nat_ip_address
}

output "kibana_public_ip" {
  value = yandex_compute_instance.kibana.network_interface.0.nat_ip_address
}

# Автогенерация Ansible inventory ТОЛЬКО с FQDN *.ru-central1.internal
resource "local_file" "ansible_inventory" {
  filename = "${path.module}/../ansible/inventory/hosts.yml"
  content  = <<-YAML
    all:
      vars:
        ansible_user: ubuntu
        ansible_ssh_private_key_file: ~/.ssh/id_ed25519
        ansible_ssh_common_args: '-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ProxyCommand="ssh -W %h:%p -i ~/.ssh/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null ubuntu@${yandex_compute_instance.bastion.network_interface.0.nat_ip_address}"'
      children:
        bastion:
          hosts:
            bastion.ru-central1.internal:
        web:
          hosts:
            web-1.ru-central1.internal:
            web-2.ru-central1.internal:
        zabbix:
          hosts:
            zabbix.ru-central1.internal:
        elasticsearch:
          hosts:
            elasticsearch.ru-central1.internal:
        kibana:
          hosts:
            kibana.ru-central1.internal:
  YAML
}
