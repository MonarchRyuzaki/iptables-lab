# Netfilter & iptables In-Depth Theory

To truly master `iptables`, we have to look past the commands and understand the architecture of the Linux kernel's networking stack. `iptables` itself is just a user-space utility. The real engine doing the heavy lifting inside the kernel is called **Netfilter**.

Here is an in-depth breakdown of the theory.

---

### 1. Netfilter: The Kernel Hooks

When a network packet arrives at the Network Interface Card (NIC), it is copied into memory (a structure called `sk_buff`) and handed to the kernel's network stack. As the packet traverses the kernel, it passes through specific "checkpoints."

**Netfilter** is a framework that registers 5 absolute checkpoints (hooks) inside the IPv4/IPv6 network stack. Whenever a packet hits one of these hooks, Netfilter pauses the packet and asks: *"Are there any rules registered here?"*

The 5 Netfilter hooks are:
1. `NF_INET_PRE_ROUTING`
2. `NF_INET_LOCAL_IN`
3. `NF_INET_FORWARD`
4. `NF_INET_LOCAL_OUT`
5. `NF_INET_POST_ROUTING`

`iptables` maps directly to these 5 hooks using what it calls **Chains**.

---

### 2. The 5 Chains (The "When")

Chains represent the *timeline* of a packet's journey. They dictate **when** your rules are evaluated.

- **PREROUTING:** Evaluated the exact millisecond the packet enters the kernel, *before* the kernel even looks at the destination IP address to decide where it should go. (Best place for changing the destination IP - DNAT).
- **INPUT:** The kernel's routing engine looked at the packet and said, *"This is addressed to me (a local process like SSH or Nginx)."* The packet is sent to the `INPUT` chain right before it hits user-space.
- **FORWARD:** The kernel looked at the packet and said, *"This is not for me, but I know how to route it to the next hop."* The packet passes *through* the machine without ever touching user-space.
- **OUTPUT:** A local user-space process (like `curl`) generates a packet. The moment it drops from user-space into the kernel, it hits the `OUTPUT` chain.
- **POSTROUTING:** The packet (whether it was forwarded or locally generated) is about to be placed on the wire by the NIC. This is your last chance to modify it. (Best place for changing the source IP - SNAT/MASQUERADE).

---

### 3. The Tables (The "What")

If Chains are *when* a packet is evaluated, **Tables** are *what* we want to do to the packet. The kernel categorizes rules into tables based on their purpose.

When a packet hits a Chain, it is processed by the Tables in a strict priority order:

1. **RAW Table:** Evaluated first. Its sole purpose is to mark a packet with `NOTRACK` so that it bypasses the `conntrack` state machine. This is used for extreme performance (e.g., dropping millions of DDoS packets before the kernel spends CPU cycles tracking their state).
2. **MANGLE Table:** Used to alter the actual IP headers of the packet. You can change the TTL (Time to Live) or set QoS (Quality of Service) marks on the packet.
3. **NAT Table:** Used to rewrite the Source or Destination IPs/Ports (Network Address Translation). **Crucial concept:** The NAT table is *only* evaluated for the **first packet** of a new connection. Once a NAT decision is made, the kernel remembers it and automatically translates all subsequent packets for that session.
4. **FILTER Table:** (The Default). This is your firewall. Its only job is to decide the fate of the packet: `ACCEPT`, `DROP`, or `REJECT`.

---

### 4. Connection Tracking (`conntrack`)

This is the most powerful feature of Netfilter. TCP is a stateful protocol, but IP (Internet Protocol) and UDP are stateless. Netfilter implements an independent state machine called `conntrack` (Connection Tracking).

It watches every packet and builds a table in memory (`/proc/net/nf_conntrack`) mapping connections into 4 states:

- **NEW:** A packet requesting a new connection (e.g., a TCP SYN).
- **ESTABLISHED:** The connection is actively communicating (e.g., the server replied).
- **RELATED:** A new connection, but it was expected because of an existing connection (e.g., FTP data channels, or an ICMP error message related to a TCP stream).
- **INVALID:** The packet doesn't match any known state, or the sequence numbers are completely wrong (often malicious or corrupted).

Because of `conntrack`, we don't have to write rules to allow return traffic out of our server. We simply tell the firewall: *"Allow everything that is ESTABLISHED or RELATED."*

---

### 5. The Complete Packet Flow

To visualize, here is the path an incoming packet takes if it is destined for an Nginx server running on your machine:

1. **Wire -> NIC** (Hardware)
2. **RAW PREROUTING** (Should we skip tracking this?)
3. **`conntrack` Engine** (Records the connection state)
4. **MANGLE PREROUTING** (Any header changes?)
5. **NAT PREROUTING** (DNAT? Port forwarding?)
6. **Routing Decision** (Kernel: *"Is the destination IP mine?"* -> Yes)
7. **MANGLE INPUT**
8. **FILTER INPUT** (Firewall: *"Is Port 80 allowed?"* -> ACCEPT)
9. **User-Space Process** (Nginx receives the HTTP request)

When Nginx replies:

1. **User-Space -> Kernel**
2. **Routing Decision** (How do I reach the client?)
3. **RAW OUTPUT**
4. **MANGLE OUTPUT**
5. **NAT OUTPUT**
6. **FILTER OUTPUT**
7. **MANGLE POSTROUTING**
8. **NAT POSTROUTING** (SNAT? Masquerade?)
9. **NIC -> Wire**

---

This architecture is why `iptables` can be confusing at first—you are fundamentally injecting rules into specific hooks in the kernel's timeline.

---

### 6. The Matrix: Tables × Chains

*Correction: Not every chain has all 4 tables!* The kernel restricts certain tables to specific chains where they logically make sense. For example, you cannot FILTER in the PREROUTING chain; you must wait until the routing decision is made (INPUT or FORWARD).

Here is the exact matrix of which Tables operate at which Chains, evaluated from Left (First) to Right (Last):

| Chain (When) | 1. RAW | 2. MANGLE | 3. NAT | 4. FILTER |
| :--- | :--- | :--- | :--- | :--- |
| **PREROUTING** | ✅ (Bypass tracking) | ✅ (Alter TTL/QoS) | ✅ (`DNAT` Port Forwarding) | ❌ |
| **INPUT** | ❌ | ✅ (Alter QoS) | ✅ (Rarely used) | ✅ (`ACCEPT`/`DROP` to local apps) |
| **FORWARD** | ❌ | ✅ (Alter QoS) | ❌ | ✅ (`ACCEPT`/`DROP` routed traffic) |
| **OUTPUT** | ✅ (Bypass tracking) | ✅ (Alter TTL/QoS) | ✅ (`DNAT` locally generated) | ✅ (`ACCEPT`/`DROP` locally generated) |
| **POSTROUTING**| ❌ | ✅ (Alter QoS) | ✅ (`SNAT` / `MASQUERADE`) | ❌ |

#### Real-World Command Examples by Intersection:

- **RAW PREROUTING:** Drop packets from state tracking the millisecond they arrive (DDoS mitigation).
  `iptables -t raw -A PREROUTING -p udp --dport 53 -j NOTRACK`

- **NAT PREROUTING:** Intercept incoming traffic on Port 80 and forward it to Port 8080.
  `iptables -t nat -A PREROUTING -p tcp --dport 80 -j DNAT --to-destination 10.0.0.5:8080`

- **FILTER INPUT:** Act as a firewall to allow SSH traffic destined for the local machine.
  `iptables -t filter -A INPUT -p tcp --dport 22 -j ACCEPT`

- **FILTER FORWARD:** Act as a firewall to allow forwarded traffic from a private subnet to the internet.
  `iptables -t filter -A FORWARD -s 10.0.0.0/24 -j ACCEPT`

- **NAT POSTROUTING:** Hide internal IP addresses behind the router's public IP before packets leave the machine.
  `iptables -t nat -A POSTROUTING -s 10.0.0.0/24 -j MASQUERADE`