#cloud-config

write_files:
  # Enable IP forwarding permanently
  - path: /etc/sysctl.d/99-nat-gateway.conf
    content: |
      net.ipv4.ip_forward = 1
      net.ipv4.conf.all.forwarding = 1
      net.ipv6.conf.all.forwarding = 1
      net.ipv4.conf.all.send_redirects = 0

  # NAT iptables rules
  - path: /etc/iptables/rules.v4
    content: |
      *nat
      :PREROUTING ACCEPT [0:0]
      :INPUT ACCEPT [0:0]
      :OUTPUT ACCEPT [0:0]
      :POSTROUTING ACCEPT [0:0]
      -A POSTROUTING -s ${network_cidr} -o eth0 -j MASQUERADE
      COMMIT
      *filter
      :INPUT ACCEPT [0:0]
      :FORWARD ACCEPT [0:0]
      :OUTPUT ACCEPT [0:0]
      -A FORWARD -i eth0 -o ens10 -m state --state RELATED,ESTABLISHED -j ACCEPT
      -A FORWARD -i ens10 -o eth0 -j ACCEPT
      COMMIT

  # Keepalived configuration — uses UNICAST (Hetzner doesn't support multicast)
  - path: /etc/keepalived/keepalived.conf
    content: |
      global_defs {
        enable_script_security
        script_user root
      }

      vrrp_script check_nat {
        script "/usr/local/bin/check-nat.sh"
        interval 2
        weight 2
        fall 3
        rise 2
      }

      vrrp_instance VI_NAT {
        state ${keepalived_state}
        interface ens10
        virtual_router_id 51
        priority ${keepalived_priority}
        advert_int 1

        # Hetzner Cloud private networks do NOT support multicast.
        # Must use unicast for VRRP peer communication.
        unicast_src_ip ${private_ip}
        unicast_peer {
          ${peer_ip}
        }

        authentication {
          auth_type PASS
          auth_pass ${keepalived_password}
        }

        # Required by keepalived even if empty (API-based failover, no VIP needed)
        virtual_ipaddress {
        }

        track_script {
          check_nat
        }

        notify_master "/usr/local/bin/nat-failover.sh MASTER"
        notify_backup "/usr/local/bin/nat-failover.sh BACKUP"
        notify_fault  "/usr/local/bin/nat-failover.sh FAULT"
      }

  # NAT health check script
  - path: /usr/local/bin/check-nat.sh
    permissions: "0755"
    content: |
      #!/bin/bash
      # Check if NAT masquerade is working
      iptables -t nat -L POSTROUTING -n | grep -q MASQUERADE
      exit $?

  # Failover script — updates Hetzner route on MASTER transition
  - path: /usr/local/bin/nat-failover.sh
    permissions: "0755"
    content: |
      #!/bin/bash
      STATE=$1
      HCLOUD_TOKEN="${hcloud_token}"
      NETWORK_ID="${network_id}"
      MY_PRIVATE_IP="${private_ip}"

      log() {
        logger -t nat-failover "$1"
        echo "$(date): $1" >> /var/log/nat-failover.log
      }

      if [ "$STATE" = "MASTER" ]; then
        log "Transitioning to MASTER — updating Hetzner network route"

        # Get existing route
        ROUTES=$(curl -s -H "Authorization: Bearer $HCLOUD_TOKEN" \
          "https://api.hetzner.cloud/v1/networks/$NETWORK_ID")

        ROUTE_EXISTS=$(echo "$ROUTES" | jq -r '.network.routes[] | select(.destination == "0.0.0.0/0") | .gateway')

        if [ -n "$ROUTE_EXISTS" ] && [ "$ROUTE_EXISTS" != "$MY_PRIVATE_IP" ]; then
          # Delete old route
          curl -s -X POST -H "Authorization: Bearer $HCLOUD_TOKEN" \
            -H "Content-Type: application/json" \
            -d "{\"destination\": \"0.0.0.0/0\", \"gateway\": \"$ROUTE_EXISTS\"}" \
            "https://api.hetzner.cloud/v1/networks/$NETWORK_ID/actions/delete_route"

          sleep 2

          # Add new route pointing to this server
          curl -s -X POST -H "Authorization: Bearer $HCLOUD_TOKEN" \
            -H "Content-Type: application/json" \
            -d "{\"destination\": \"0.0.0.0/0\", \"gateway\": \"$MY_PRIVATE_IP\"}" \
            "https://api.hetzner.cloud/v1/networks/$NETWORK_ID/actions/add_route"

          log "Route updated to $MY_PRIVATE_IP"
        else
          log "Route already points to this server or no route found"
        fi
      else
        log "State changed to $STATE — no action taken"
      fi

runcmd:
  # Apply sysctl settings
  - sysctl --system

  # Ensure ens10 (private network interface) is up
  - |
    for i in $(seq 1 30); do
      if ip link show ens10 > /dev/null 2>&1; then
        echo "ens10 is up"
        break
      fi
      echo "Waiting for ens10... ($i/30)"
      sleep 5
    done

  # Install packages AFTER network is available (NAT gateways have public IPs)
  - apt-get update
  - apt-get install -y keepalived iptables-persistent jq curl

  # Apply iptables rules
  - iptables-restore < /etc/iptables/rules.v4

  # Start keepalived
  - systemctl enable keepalived
  - systemctl start keepalived

  # Log completion
  - echo "NAT Gateway setup complete" | tee /var/log/nat-gateway-init.log
