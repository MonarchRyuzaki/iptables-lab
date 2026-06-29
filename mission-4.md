# Mission 4: The NAT Table - POSTROUTING (The Gateway)

## The Mission
Configure the server to act as a router/gateway for the internal subnet, utilizing the `FORWARD` chain and the `MASQUERADE` target to provide internet access to clients.

## The Solution (Commands Executed)

### On the Client (`10.0.5.20`)
```bash
# Force the client to use our Server as the gateway
ip route del default
ip route add default via 10.0.5.10
```

### On the Server (`10.0.5.10`)
```bash
# 1. Disable ICMP Redirects (Forces traffic to route through us instead of bypassing)
sysctl -w net.ipv4.conf.all.send_redirects=0
sysctl -w net.ipv4.conf.default.send_redirects=0
sysctl -w net.ipv4.conf.eth0.send_redirects=0

# 2. Secure the FORWARD chain
iptables -P FORWARD DROP

# 3. Allow return traffic 
iptables -A FORWARD -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT

# 4. Allow our internal subnet to forward packets OUT
iptables -A FORWARD -s 10.0.5.0/24 -j ACCEPT

# 5. The Magic: Masquerade (Source NAT) the packets
iptables -t nat -A POSTROUTING -s 10.0.5.0/24 -j MASQUERADE
```

## Execution Logs & Output

**1. Injecting Rules (Server: `10.0.5.10`)**
```text
root@d82be795570e:/# sysctl -w net.ipv4.ip_forward=1
sysctl: setting key "net.ipv4.ip_forward", ignoring: Read-only file system
net.ipv4.ip_forward = 1
root@d82be795570e:/# iptables -P FORWARD DROP
root@d82be795570e:/# iptables -A FORWARD -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
root@d82be795570e:/# iptables -A FORWARD -s 10.0.5.0/24 -j ACCEPT
root@d82be795570e:/# iptables -t nat -A POSTROUTING -s 10.0.5.0/24 -j MASQUERADE
```
*(Note: Docker threw a "Read-only" error for `ip_forward`, but the output confirmed it was already set to `1` globally by the Docker daemon).*

## SRE Testing & Observations

**1. Initial Routing Test (Client)**
```text
root@3d8172455681:/# ping -c 3 8.8.8.8
PING 8.8.8.8 (8.8.8.8) 56(84) bytes of data.
64 bytes from 8.8.8.8: icmp_seq=1 ttl=111 time=27.0 ms
From 10.0.5.10 icmp_seq=2 Redirect Host(New nexthop: 10.0.5.1)
```
*Observation:* We experienced a classic Linux "ICMP Redirect". The server saw the client was on the same subnet as the real gateway and told it to bypass the firewall. We had to disable `send_redirects` to force the traffic through the `FORWARD` chain.

**2. Final Gateway Test (Client)**
```text
root@3d8172455681:/# ping -c 3 8.8.8.8
PING 8.8.8.8 (8.8.8.8) 56(84) bytes of data.
64 bytes from 8.8.8.8: icmp_seq=1 ttl=110 time=30.0 ms
...
3 packets transmitted, 3 received, 0% packet loss, time 2003ms
```
*Observation:* The Gateway is fully functional. The ping was successfully masqueraded, forwarded to the internet, and the response was routed back to the client! Notice that the ICMP Redirect is completely gone, and the packet was truly routed.
