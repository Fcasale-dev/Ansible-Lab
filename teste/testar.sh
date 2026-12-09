#!/usr/bin/env bash
# Sobe containers descartáveis com systemd, aplica as roles base e docker e a atualização, e confere idempotência.
set -euo pipefail
cd "$(dirname "$0")/.."
CONTAINERS=(lab-debian12 lab-arch)

limpar() { docker rm -f "${CONTAINERS[@]}" >/dev/null 2>&1 || true; }
trap limpar EXIT

SYSTEMD=(--privileged --cgroupns=host -v /sys/fs/cgroup:/sys/fs/cgroup:rw)
docker run -d --name lab-debian12 "${SYSTEMD[@]}" geerlingguy/docker-debian12-ansible >/dev/null
docker run -d --name lab-arch "${SYSTEMD[@]}" archlinux:latest /usr/lib/systemd/systemd >/dev/null
# A imagem do Arch não traz Python, que o Ansible precisa no alvo
docker exec lab-arch pacman -Sy --noconfirm --needed python >/dev/null
sleep 3

export ANSIBLE_CONFIG=ansible.cfg
INV=teste/inventario.yml
ansible-playbook -i "$INV" teste/site.yml
echo ">>> segunda execução (não pode haver mudanças)"
ansible-playbook -i "$INV" teste/site.yml | tee /dev/stderr | grep -E 'changed=0 .*failed=0' -c | grep -qx 2
ansible-playbook -i "$INV" playbooks/atualizar.yml
echo ">>> tudo certo"
