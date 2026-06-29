# Iptables Lab Missions

### Mission 1: The FILTER Table & The State Machine
You must implement a strict "Default Deny" policy without breaking existing SSH sessions.
1. **Stateful Tracking:** Add a rule to `INPUT` that explicitly allows packets belonging to `ESTABLISHED` or `RELATED` connections using the `conntrack` module.
2. **Loopback:** Allow all traffic on the `lo` interface.
3. **SSH Access:** Allow incoming TCP connections on Port 22.
4. **The Trapdoor:** Change the default policy of the `INPUT` chain to **DROP**.

### Mission 2: Advanced Rate Limiting & DoS Protection
You are under attack. You need to use advanced `iptables` modules to protect the server.
1. **Connection Limits (`connlimit`):** Reject any single IP address that tries to open more than 5 simultaneous SSH connections.
2. **Brute Force Protection (`recent`):** Log and DROP an IP address if it attempts to hit Port 22 more than 3 times within 60 seconds.
3. **Ping Floods (`limit`):** Allow ICMP Echo Requests (ping), but limit them to 1 ping per second to prevent ICMP floods.

### Mission 3: The NAT Table - PREROUTING (DNAT)
You are running a Go backend on Port `8080`, but external clients are hitting Port `80`.
1. Use the `nat` table and the `PREROUTING` chain.
2. Create a **DNAT (Destination NAT)** rule to intercept TCP Port 80 and seamlessly rewrite the destination port to 8080.

### Mission 4: The NAT Table - POSTROUTING (The Gateway)
You want this server to act as a router for a private subnet (this is the exact mechanism underlying Docker, Kubernetes, and AWS NAT Gateways).
1. Temporarily enable Kernel IP Forwarding: `sysctl -w net.ipv4.ip_forward=1`
2. Change the default `FORWARD` policy to DROP, but explicitly ALLOW traffic originating from your internal subnet (e.g., `10.0.0.0/24`).
3. Use the `nat` table and the `POSTROUTING` chain to apply the **MASQUERADE** target. This rewrites the internal IPs to your server's public IP before they leave `eth0`.

### Mission 5: The MANGLE Table (Stealth & Obfuscation)
You want to hide the fact that this is a Linux server acting as a router.
1. When Linux routes a packet, it decrements the TTL (Time To Live) by 1. This exposes the fact that there is a router in the middle.
2. Use the `mangle` table in the `PREROUTING` or `POSTROUTING` chain to forcibly increase the TTL by 1, effectively hiding your router from `traceroute` hops.

### Mission 6: User-Defined Chains & Logging
Dumping 50 rules into the `INPUT` chain is bad engineering. You need to organize.
1. Create a custom chain called `LOG_AND_DROP`.
2. Configure this custom chain to first send the packet to the **LOG** target (which writes to `/var/log/syslog`), and then send it to the **DROP** target.
3. In your main `INPUT` chain, instead of just dropping invalid packets, jump (`-j`) them to your `LOG_AND_DROP` chain.

### Mission 7: Persistence
`iptables` rules are stored entirely in RAM. If the server reboots, everything is lost.
1. Export your masterpiece configuration to a file using `iptables-save > rules.v4`.
2. Wipe all your rules with `iptables -F` and `iptables -t nat -F`.
3. Restore them instantly using `iptables-restore < rules.v4`.
