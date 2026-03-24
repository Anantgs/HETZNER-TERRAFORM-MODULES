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

  # Wait for network to be ready
  - |
    for i in $(seq 1 60); do
      if ip link show ens10 > /dev/null 2>&1; then
        echo "ens10 is up"
        break
      fi
      echo "Waiting for ens10... ($i/60)"
      sleep 5
    done

  # Wait for outbound connectivity via NAT gateway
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

  # Install K3s as first server (init cluster)
  - |
    if [ "${server_index}" = "0" ]; then
      curl -sfL https://get.k3s.io | \
        INSTALL_K3S_VERSION="${k3s_version}" \
        K3S_TOKEN="${k3s_token}" \
        sh -s - server \
          --cluster-init \
          --tls-san "${lb_address}" \
          --node-ip "${private_ip}" \
          --advertise-address "${private_ip}" \
          --flannel-iface ens10 \
          --disable servicelb \
          --disable traefik \
          --write-kubeconfig-mode 644 \
          --etcd-expose-metrics
    else
      # Wait for first server to be ready
      echo "Waiting for K3s init server at ${first_server_ip}..."
      for i in $(seq 1 120); do
        if curl -sk "https://${first_server_ip}:6443/ping" 2>/dev/null | grep -q "pong"; then
          echo "K3s init server is ready"
          break
        fi
        echo "Waiting... ($i/120)"
        sleep 10
      done

      # Join as additional server
      curl -sfL https://get.k3s.io | \
        INSTALL_K3S_VERSION="${k3s_version}" \
        K3S_TOKEN="${k3s_token}" \
        sh -s - server \
          --server "https://${first_server_ip}:6443" \
          --tls-san "${lb_address}" \
          --node-ip "${private_ip}" \
          --advertise-address "${private_ip}" \
          --flannel-iface ens10 \
          --disable servicelb \
          --disable traefik \
          --write-kubeconfig-mode 644 \
          --etcd-expose-metrics
    fi

  - echo "K3s server ${server_index} setup complete" >> /var/log/k3s-init.log
