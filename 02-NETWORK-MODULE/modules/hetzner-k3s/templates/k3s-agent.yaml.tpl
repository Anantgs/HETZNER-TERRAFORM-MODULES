#cloud-config

write_files:
  - path: /etc/sysctl.d/99-k3s.conf
    content: |
      net.bridge.bridge-nf-call-iptables  = 1
      net.bridge.bridge-nf-call-ip6tables = 1
      net.ipv4.ip_forward                 = 1

  - path: /etc/modules-load.d/k3s.conf
    content: |
      br_netfilter
      overlay

runcmd:
  # Apply sysctl
  - modprobe br_netfilter
  - modprobe overlay
  - sysctl --system

  # Wait for private network interface
  - |
    for i in $(seq 1 60); do
      if ip link show ens10 > /dev/null 2>&1; then
        echo "ens10 is up"
        break
      fi
      echo "Waiting for ens10... ($i/60)"
      sleep 5
    done

  # Wait for NAT gateway to be ready (test outbound connectivity)
  - |
    echo "Waiting for outbound connectivity via NAT gateway..."
    for i in $(seq 1 120); do
      if curl -s --connect-timeout 5 https://get.k3s.io > /dev/null 2>&1; then
        echo "Outbound connectivity confirmed"
        break
      fi
      echo "Waiting for NAT... ($i/120)"
      sleep 10
    done

  # Install packages AFTER network is ready (nodes have no public IP)
  - apt-get update && apt-get install -y curl jq open-iscsi nfs-common apparmor apparmor-utils

  # Wait for K3s server to be ready
  - |
    echo "Waiting for K3s server at ${first_server_ip}..."
    for i in $(seq 1 180); do
      if curl -sk "https://${first_server_ip}:6443/ping" 2>/dev/null | grep -q "pong"; then
        echo "K3s server is ready"
        break
      fi
      echo "Waiting... ($i/180)"
      sleep 10
    done

  # Install K3s agent
  - |
    LABEL_ARGS=""
    if [ -n "${node_labels}" ]; then
      LABEL_ARGS="--node-label ${node_labels}"
    fi

    TAINT_ARGS=""
    if [ -n "${node_taints}" ]; then
      TAINT_ARGS="--node-taint ${node_taints}"
    fi

    NODE_IP_ARGS=""
    if [ -n "${private_ip}" ]; then
      NODE_IP_ARGS="--node-ip ${private_ip}"
    fi

    curl -sfL https://get.k3s.io | \
      INSTALL_K3S_VERSION="${k3s_version}" \
      K3S_TOKEN="${k3s_token}" \
      K3S_URL="https://${first_server_ip}:6443" \
      sh -s - agent \
        $NODE_IP_ARGS \
        --flannel-iface ens10 \
        $LABEL_ARGS \
        $TAINT_ARGS

  - echo "K3s ${pool_name} agent ${agent_index} setup complete" >> /var/log/k3s-init.log
