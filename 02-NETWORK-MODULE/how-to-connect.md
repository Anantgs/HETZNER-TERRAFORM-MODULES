# Connecting to Your K3s Cluster from Local Machine

Since all K3s nodes are in **private subnets** (EKS-style), there are two ways to interact with the cluster from your local machine.

---

## Method 1: kubectl via Load Balancer (Recommended)

The Load Balancer exposes the K3s API on port **6443** with a public IP.
You just need the kubeconfig file.

### Step-by-step

```bash
# 1. After terraform apply, get the SSH key path
SSH_KEY=$(terraform output -raw ssh_private_key_path)

# 2. Get bastion IP and first server private IP
BASTION_IP=$(terraform output -raw bastion_public_ip)
LB_IP=$(terraform output -raw load_balancer_ipv4)

# 3. Fetch kubeconfig via bastion jump
ssh -o StrictHostKeyChecking=no \
    -o ProxyJump=root@${BASTION_IP} \
    -i ${SSH_KEY} \
    root@10.0.101.10 \
    'cat /etc/rancher/k3s/k3s.yaml' \
    | sed "s/127.0.0.1/${LB_IP}/g" \
    > kubeconfig.yaml

# 4. Use it
export KUBECONFIG=$(pwd)/kubeconfig.yaml
kubectl get nodes
kubectl get pods -A
```

### Or use the terraform output directly

```bash
eval "$(terraform output -raw kubeconfig_command)" > kubeconfig.yaml
export KUBECONFIG=$(pwd)/kubeconfig.yaml
kubectl get nodes
```

### How it works

```
Your Mac                    Hetzner Cloud
─────────                   ─────────────
kubectl ──── HTTPS:6443 ───→ Load Balancer (public IP)
                                   │
                                   ▼
                            K3s Server 1 (10.0.101.10) ← private subnet
                            K3s Server 2 (10.0.102.11) ← private subnet
                            K3s Server 3 (10.0.103.12) ← private subnet
```

- You never directly touch the K3s servers
- LB health-checks all 3 servers and routes to healthy ones
- TLS is handled by K3s (self-signed CA)

---

## Method 2: SSH into Nodes (for debugging)

All nodes are private, so you **must jump through the bastion host**.

### SSH to a K3s server node

```bash
SSH_KEY=$(terraform output -raw ssh_private_key_path)
BASTION_IP=$(terraform output -raw bastion_public_ip)

# Jump to first K3s server
ssh -J root@${BASTION_IP} -i ${SSH_KEY} root@10.0.101.10

# Jump to a worker node
ssh -J root@${BASTION_IP} -i ${SSH_KEY} root@10.0.101.10  # agent-1
ssh -J root@${BASTION_IP} -i ${SSH_KEY} root@10.0.102.11  # agent-2
ssh -J root@${BASTION_IP} -i ${SSH_KEY} root@10.0.103.12  # agent-3
```

### Or use terraform output

```bash
eval "$(terraform output -raw ssh_to_server_command)"
```

### Configure SSH config for convenience

Add this to `~/.ssh/config`:

```ssh-config
# Bastion Host
Host k3s-bastion
    HostName <BASTION_PUBLIC_IP>
    User root
    IdentityFile <PATH_TO_SSH_KEY>

# K3s Server 1
Host k3s-server-1
    HostName 10.0.101.10
    User root
    IdentityFile <PATH_TO_SSH_KEY>
    ProxyJump k3s-bastion

# K3s Server 2
Host k3s-server-2
    HostName 10.0.102.11
    User root
    IdentityFile <PATH_TO_SSH_KEY>
    ProxyJump k3s-bastion

# K3s Server 3
Host k3s-server-3
    HostName 10.0.103.12
    User root
    IdentityFile <PATH_TO_SSH_KEY>
    ProxyJump k3s-bastion

# K3s Agent 1
Host k3s-agent-1
    HostName 10.0.101.10
    User root
    IdentityFile <PATH_TO_SSH_KEY>
    ProxyJump k3s-bastion

# K3s Agent 2
Host k3s-agent-2
    HostName 10.0.102.11
    User root
    IdentityFile <PATH_TO_SSH_KEY>
    ProxyJump k3s-bastion

# K3s Agent 3
Host k3s-agent-3
    HostName 10.0.103.12
    User root
    IdentityFile <PATH_TO_SSH_KEY>
    ProxyJump k3s-bastion
```

Then simply:
```bash
ssh k3s-server-1
ssh k3s-agent-2
```

---

## Method 3: SOCKS Proxy (for full private access)

If you need to access services running inside the cluster's private network
(e.g. internal dashboards), set up a SOCKS proxy through the bastion:

```bash
# Start SOCKS proxy on local port 1080
ssh -D 1080 -N -f root@${BASTION_IP} -i ${SSH_KEY}

# Configure kubectl to use proxy (optional)
HTTPS_PROXY=socks5://127.0.0.1:1080 kubectl get nodes

# Or configure browser proxy for accessing K8s dashboards
# Set browser SOCKS proxy to 127.0.0.1:1080
```

---

## Quick Reference

| Action | Command |
|--------|---------|
| Get kubeconfig | `eval "$(terraform output -raw kubeconfig_command)" > kubeconfig.yaml` |
| SSH to server | `terraform output -raw ssh_to_server_command` |
| Get bastion IP | `terraform output -raw bastion_public_ip` |
| Get LB IP | `terraform output -raw load_balancer_ipv4` |
| Get SSH key | `terraform output -raw ssh_private_key_path` |
| List server IPs | `terraform output k3s_server_private_ips` |
| List agent IPs | `terraform output k3s_agent_private_ips` |

---

## Security Notes

1. **Restrict `allowed_ssh_ips`** — Set to your IP address (`["YOUR_IP/32"]`) to limit bastion access
2. **Restrict `allowed_k8s_api_ips`** — Limit who can reach the K8s API through the LB
3. **Never expose kubeconfig** — Treat it like a password
4. **Rotate SSH keys** — Periodically update the SSH key in Hetzner
5. **Consider disabling bastion** — Set `enable_bastion = false` if using a VPN instead
