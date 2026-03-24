# Architecture Diagram

```mermaid
flowchart TB
    subgraph Internet["☁ Internet"]
        User["👤 Your Local Machine"]
    end

    User -->|"kubectl → port 6443"| LB
    User -->|"SSH (port 22)"| Bastion
    User -->|"HTTP/HTTPS → port 80/443"| LB

    subgraph Hetzner["Hetzner Cloud Network — VPC — 10.0.0.0/16"]
        subgraph Public["Public Subnets — edge only"]
            subgraph PubSub1["public-1 · 10.0.1.0/24"]
                NAT1["🔀 NAT-GW-1\n10.0.1.1\nMASTER — keepalived"]
                Bastion["🏰 Bastion Host\n10.0.1.100\nPublic IP ✓"]
            end
            subgraph PubSub2["public-2 · 10.0.2.0/24"]
                NAT2["🔀 NAT-GW-2\n10.0.2.1\nBACKUP — keepalived"]
            end
            subgraph PubSub3["public-3 · 10.0.3.0/24"]
                PubEmpty["reserved"]
            end
        end

        LB["⚖️ Load Balancer — Public IP ✓\nPorts: 6443 — 80 — 443"]

        subgraph Private["Private Subnets — ALL K3s nodes — NO public IPs"]
            subgraph PriSub1["private-1 · 10.0.101.0/24"]
                Server1["🖥 K3s Server 1\n10.0.101.10\nControl Plane"]
                Agent1["📦 K3s Agent 1\n10.0.101.10\nWorker"]
            end
            subgraph PriSub2["private-2 · 10.0.102.0/24"]
                Server2["🖥 K3s Server 2\n10.0.102.11\nControl Plane"]
                Agent2["📦 K3s Agent 2\n10.0.102.11\nWorker"]
            end
            subgraph PriSub3["private-3 · 10.0.103.0/24"]
                Server3["🖥 K3s Server 3\n10.0.103.12\nControl Plane"]
                Agent3["📦 K3s Agent 3\n10.0.103.12\nWorker"]
            end
        end

        LB -->|"private network"| Server1
        LB -->|"private network"| Server2
        LB -->|"private network"| Server3

        Bastion -.->|"SSH jump — ProxyJump"| Server1
        Bastion -.->|"SSH jump"| Server2
        Bastion -.->|"SSH jump"| Agent1

        NAT1 -->|"VRRP failover"| NAT2

        Server1 -->|"outbound via NAT"| NAT1
        Agent1 -->|"outbound via NAT"| NAT1
        Server2 -->|"outbound via NAT"| NAT1
        Agent2 -->|"outbound via NAT"| NAT1

        Server1 <-->|"etcd replication"| Server2
        Server2 <-->|"etcd replication"| Server3
    end

    NAT1 -->|"MASQUERADE to Internet"| Internet

    style Public fill:#e8f5e9,stroke:#4caf50,stroke-width:2px
    style Private fill:#e3f2fd,stroke:#2196f3,stroke-width:2px
    style LB fill:#fff3e0,stroke:#ff9800,stroke-width:2px
    style Bastion fill:#fce4ec,stroke:#e91e63,stroke-width:2px
    style Internet fill:#f3e5f5,stroke:#9c27b0,stroke-width:1px
```

## Traffic Flows

| Flow | Path |
|------|------|
| **kubectl** | Local → LB (public IP:6443) → K3s Server (private) |
| **SSH to nodes** | Local → Bastion (public IP:22) → K3s Node (private IP:22) |
| **App traffic** | Internet → LB (public IP:80/443) → K3s Server → Pod |
| **Node outbound** | K3s Node → NAT Gateway → Internet |
| **etcd sync** | K3s Server ↔ K3s Server (private network) |
| **NAT failover** | NAT-GW-1 (MASTER) ↔ NAT-GW-2 (BACKUP) via VRRP |
