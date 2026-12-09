# ansible-lab

[![CI](https://github.com/Fcasale-dev/ansible-lab/actions/workflows/ci.yml/badge.svg)](https://github.com/Fcasale-dev/ansible-lab/actions/workflows/ci.yml)

Playbooks e roles Ansible para o dia a dia de servidores Linux: configuração base, Docker, preparação de nós Kubernetes, atualização em lotes e criação de VMs no Proxmox.

Funciona em **Debian** e **Arch Linux**. Cada push roda o `ansible-lint` (perfil *production*) e aplica as roles em containers Debian 12 e Arch, executando tudo duas vezes para garantir que a segunda execução não muda nada (idempotência).

## Conteúdo

| Caminho | O que faz |
|---|---|
| `roles/base` | Pacotes essenciais, fuso horário, chrony, usuários administradores com chave SSH e sudo, SSH endurecido (sem senha e sem root), atualizações de segurança automáticas no Debian |
| `roles/docker` | Docker Engine e compose (repositório oficial no Debian, pacotes oficiais no Arch), com limite de tamanho dos logs |
| `roles/k8s_node` | Pré-requisitos do kubeadm: swap desligado, módulos `overlay`/`br_netfilter`, sysctl, containerd com cgroup do systemd, kubelet/kubeadm/kubectl com versão travada (`dpkg hold` no Debian, `IgnorePkg` no Arch) |
| `playbooks/atualizar.yml` | Atualiza pacotes em lotes (`serial`), para no primeiro erro e reinicia só quando precisa (no Arch, quando o kernel em uso foi substituído) e você permite |
| `playbooks/proxmox-clonar-vm.yml` | Clona um template cloud-init no Proxmox via API (token guardado no Ansible Vault), ajusta CPU, memória e rede e liga a VM |
| `teste/` | Inventário e script que sobem containers descartáveis e validam as roles |

## Uso

```bash
ansible-galaxy collection install -r requirements.yml

cp inventario.exemplo.yml inventario.yml          # ajuste os hosts
cp group_vars/all/vault.exemplo.yml group_vars/all/vault.yml
ansible-vault encrypt group_vars/all/vault.yml

ansible-playbook site.yml                          # base + docker + k8s
ansible-playbook playbooks/atualizar.yml -l servidores -e reiniciar=true
ansible-playbook playbooks/proxmox-clonar-vm.yml -e nome=web-02 -e vmid=120 --ask-vault-pass
```

Para rodar os testes localmente é preciso ter Docker e a coleção `community.docker`:

```bash
bash teste/testar.sh
```

## Variáveis principais

| Variável | Padrão | Descrição |
|---|---|---|
| `base_admin_users` | `[]` | Lista de `{name, chave_publica}` |
| `base_timezone` | `America/Sao_Paulo` | Fuso horário |
| `base_ssh_porta` | `22` | Porta do SSH |
| `base_ssh_permitir_senha` | `false` | Login SSH por senha |
| `docker_usuarios` | `[]` | Usuários adicionados ao grupo `docker` |
| `k8s_node_versao` | `1.34` | Versão menor do repositório do Kubernetes (Debian; no Arch vale a versão do repositório `extra`) |

## Por que não há atualização automática no Arch

O Arch é *rolling release*: uma atualização pode exigir intervenção manual (avisos em archlinux.org/news). Por isso a role `base` só liga atualizações automáticas no Debian, e no Arch a atualização é feita pelo `playbooks/atualizar.yml`, quando você decide rodar.
