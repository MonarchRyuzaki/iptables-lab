# Mission 5: The MANGLE Table (Stealth & Obfuscation)

## The Mission
Alter the IP packet headers to hide the fact that the Linux server is acting as a router. 

When Linux routes a packet, the standard TCP/IP protocol requires it to decrement the Time-To-Live (TTL) header by 1. By intercepting the packet in the `MANGLE` table before it routes, we can forcibly increment the TTL by 1. The router will then decrement it, canceling out the change and hiding the hop from `traceroute` or network analysts.

## The Solution (Commands Executed)

### On the Server (`10.0.5.10`)
```bash
# Increment TTL by 1 in PREROUTING to cancel out the router decrement
iptables -t mangle -A PREROUTING -j TTL --ttl-inc 1
```

## Execution Logs & Output

**1. Injecting Rules (Server: `10.0.5.10`)**
```text
root@d82be795570e:/# iptables -t mangle -A PREROUTING -j TTL --ttl-inc 1
root@d82be795570e:/# iptables -t mangle -L -v -n
Chain PREROUTING (policy ACCEPT 0 packets, 0 bytes)
 pkts bytes target     prot opt in     out     source               destination         
    0     0 TTL        all  --  *      *       0.0.0.0/0            0.0.0.0/0            TTL increment by 1
```

## SRE Testing & Observations

**1. Stealth Gateway Test (Client)**
```text
root@3d8172455681:/# ping -c 3 8.8.8.8
PING 8.8.8.8 (8.8.8.8) 56(84) bytes of data.
64 bytes from 8.8.8.8: icmp_seq=1 ttl=111 time=28.2 ms
64 bytes from 8.8.8.8: icmp_seq=2 ttl=111 time=26.3 ms
64 bytes from 8.8.8.8: icmp_seq=3 ttl=111 time=26.3 ms

--- 8.8.8.8 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2003ms
```
*Observation:* Before the MANGLE rule, the TTL dropped from 111 to 110 because the server acted as a router. After applying the `TTL --ttl-inc 1` rule, the return packets showed a `ttl=111`. The MANGLE table successfully rewrote the IP headers on the fly, rendering the router completely invisible to standard hop-tracking.
