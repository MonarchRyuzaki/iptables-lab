# iptables-lab

A hands-on, Docker-isolated masterclass for mastering Linux `netfilter` and `iptables`.

This lab spins up an isolated server and client environment where you can safely experiment with firewall rules, rate limiting, and network address translation (NAT) without locking yourself out of your actual machine.

## Architecture

- **Server (`10.0.5.10`)**: A privileged container (`NET_ADMIN`) acting as the firewall and router.
- **Client (`10.0.5.20`)**: A container acting as the end-user/attacker, used to verify the server's rules.

## Quick Start

1. Clone the repository.
   ```bash
   git clone https://github.com/MonarchRyuzaki/iptables-lab
   ```
2. Make the setup script executable:
   ```bash
   chmod +x setup.sh
   ```
3. Run the setup script to spin up the containers and install all required network utilities (`iptables`, `curl`, `netcat`, `ping`):
   ```bash
   ./setup.sh
   ```

## The Missions

This lab is structured into 7 distinct SRE-focused missions. The detailed execution logs, commands, and expected outputs for each mission are documented in their respective markdown files:

1. **[Mission 1](mission-1.md): The FILTER Table & The State Machine** - Implement a strict "Default Deny" policy.
2. **[Mission 2](mission-2.md): Advanced Rate Limiting** - Protect against SSH brute-forcing and Ping floods.
3. **[Mission 3](mission-3.md): PREROUTING (DNAT)** - Use Port Forwarding to stealthily redirect traffic from Port 80 to an 8080 backend.
4. **[Mission 4](mission-4.md): POSTROUTING (The Gateway)** - Turn the server into a router using the `FORWARD` chain and `MASQUERADE`.
5. **[Mission 5](mission-5.md): The MANGLE Table** - Alter IP packet headers to hide the router's hop from `traceroute`.
6. **[Mission 6](mission-6.md): Custom Chains** - Build a `LOG_AND_DROP` chain to gracefully track dropped packets.
7. **[Mission 7](mission-7.md): Persistence** - Master disaster recovery by dumping and restoring kernel memory states.

## Teardown

When you are finished with the lab, you can cleanly destroy the network and containers by running:
```bash
docker compose down
```
