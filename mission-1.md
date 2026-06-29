# Mission 1: The FILTER Table & The State Machine

## The Mission
Implement a strict "Default Deny" policy without breaking existing SSH sessions using the `FILTER` table.

## The Solution (Commands Executed)
```bash
# 1. Stateful Tracking: Allow packets belonging to ESTABLISHED or RELATED connections
iptables -A INPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT

# 2. Loopback: Allow all traffic on the local 'lo' interface
iptables -A INPUT -i lo -j ACCEPT

# 3. SSH Access: Allow incoming TCP connections on Port 22
iptables -A INPUT -p tcp --dport 22 -j ACCEPT

# 4. The Trapdoor: Change the default policy of the INPUT chain to DROP
iptables -P INPUT DROP
```

## Execution Logs & Output

**1. Injecting Rules & Verification (Server: `10.0.5.10`)**
```text
root@d82be795570e:/# iptables -A INPUT -m conntrack -ctstate ESTABLISHED,RELATED -j ACCEPT
iptables v1.8.11 (nf_tables): --set-counters packet counter not numeric
Try `iptables -h' or 'iptables --help' for more information.
root@d82be795570e:/# iptables -A INPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
root@d82be795570e:/# iptables -A INPUT -i lo -j ACCEPT
root@d82be795570e:/# iptables -A INPUT -p tcp --dport 22 -j ACCEPT
root@d82be795570e:/# iptables -P INPUT DROP
root@d82be795570e:/# iptables -L INPUT -v -n --line-numbers
Chain INPUT (policy DROP 0 packets, 0 bytes)
num   pkts bytes target     prot opt in     out     source               destination         
1        0     0 ACCEPT     all  --  *      *       0.0.0.0/0            0.0.0.0/0            ctstate RELATED,ESTABLISHED
2        0     0 ACCEPT     all  --  lo     *       0.0.0.0/0            0.0.0.0/0           
3        0     0 ACCEPT     tcp  --  *      *       0.0.0.0/0            0.0.0.0/0            tcp dpt:22
```
*(Note: Caught a minor typo `-ctstate` instead of `--ctstate` and successfully self-corrected).*

## SRE Testing & Observations

**1. Baseline Ping (Before Trapdoor)**
```text
root@651f84aa8ca8:/# ping -c 3 10.0.5.10
PING 10.0.5.10 (10.0.5.10) 56(84) bytes of data.
64 bytes from 10.0.5.10: icmp_seq=1 ttl=64 time=0.107 ms
...
3 packets transmitted, 3 received, 0% packet loss, time 2028ms
```

**2. Verifying the Trapdoor (Ping blocked)**
```text
root@651f84aa8ca8:/# ping -c 3 10.0.5.10
PING 10.0.5.10 (10.0.5.10) 56(84) bytes of data.
^C
--- 10.0.5.10 ping statistics ---
3 packets transmitted, 0 received, 100% packet loss, time 2050ms
```

**3. Verifying Blocked Ports vs Explicitly Allowed Ports**
```text
root@651f84aa8ca8:/# nc -zv -w 3 10.0.5.10 80
iptables_server.iptables-lab_lab_net [10.0.5.10] 80 (http) : Connection timed out
root@651f84aa8ca8:/# nc -zv -w 3 10.0.5.10 22
iptables_server.iptables-lab_lab_net [10.0.5.10] 22 (ssh) : Connection refused
```

### Observation Summary
The architecture successfully dropped unrecognized inbound traffic (Ping and Port 80 timed out completely). The explicit allowance for Port 22 was successful (Port 22 returned "Connection refused", meaning the firewall allowed the packet through the gate, but the OS responded because no SSH daemon was actively listening). The Default Deny posture is confirmed to be working perfectly.
