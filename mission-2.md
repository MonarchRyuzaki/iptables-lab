# Mission 2: Advanced Rate Limiting & DoS Protection

## The Mission
Implement advanced defense mechanisms using `iptables` modules to protect the server from SSH Brute Force attacks, Connection floods, and ICMP (Ping) floods.

## The Solution (Commands Executed)
```bash
# 1. ICMP Ping Flood Protection (Initial Attempt)
iptables -A INPUT -p icmp --icmp-type echo-request -m limit --limit 1/s -j ACCEPT

# 2. Connection Limit for SSH
iptables -I INPUT 3 -p tcp --dport 22 -m connlimit --connlimit-above 5 -j REJECT

# 3. SSH Brute Force Trap (Drop if > 3 hits in 60s)
iptables -I INPUT 3 -p tcp --dport 22 -m conntrack --ctstate NEW -m recent --update --seconds 60 --hitcount 4 --name SSH_BRUTE -j DROP

# 4. SSH Brute Force Sensor (Record new hits)
iptables -I INPUT 4 -p tcp --dport 22 -m conntrack --ctstate NEW -m recent --set --name SSH_BRUTE
```

## Execution Logs & Output

**1. Injecting Rules & Verification (Server: `10.0.5.10`)**
```text
root@d82be795570e:/# iptables -A INPUT -p icmp --icmp-type echo-request -m limit --limit 1/s -j ACCEPT
root@d82be795570e:/# iptables -I INPUT 3 -p tcp --dport 22 -m connlimit --connlimit-above 5 -j REJECT
root@d82be795570e:/# iptables -I INPUT 3 -p tcp --dport 22 -m conntract --ctstate NEW -m recent --update --seconds 60 --hitcount 4 --name SSH_BRUTE -j DROP
iptables v1.8.11 (nf_tables): Couldn't load match `conntract':No such file or directory
root@d82be795570e:/# iptables -I INPUT 3 -p tcp --dport 22 -m conntrack --ctstate NEW -m recent --update --seconds 60 --hitcount 4 --name SSH_BRUTE -j DROP
root@d82be795570e:/# iptables -I INPUT 4 -p tcp --dport 22 -m conntrack --ctstate NEW -m recent --set --name SSH_BRUTE
root@d82be795570e:/# iptables -L INPUT -v -n --line-numbers
...
3        0     0 DROP       tcp  --  *      *       0.0.0.0/0            0.0.0.0/0            tcp dpt:22 ctstate NEW recent: UPDATE seconds: 60 hit_count: 4 name: SSH_BRUTE
4        0     0            tcp  --  *      *       0.0.0.0/0            0.0.0.0/0            tcp dpt:22 ctstate NEW recent: SET name: SSH_BRUTE
...
7        0     0 ACCEPT     icmp --  *      *       0.0.0.0/0            0.0.0.0/0            icmptype 8 limit: avg 1/sec burst 5
```
*(Note: Caught a typo `conntract` and self-corrected).*

## SRE Testing & Observations

**1. ICMP Ping Flood Test**
```text
root@651f84aa8ca8:/# ping -f 10.0.5.10
...
69534 packets transmitted, 69534 received, 0% packet loss, time 2646ms
```
*Observation: The ping flood completely bypassed our rate limit rule!*

**2. SSH Brute Force Test**
```text
root@651f84aa8ca8:/# for i in {1..5}; do nc -zv -w 1 10.0.5.10 22; done
iptables_server.iptables-lab_lab_net [10.0.5.10] 22 (ssh) : Connection refused
iptables_server.iptables-lab_lab_net [10.0.5.10] 22 (ssh) : Connection refused
iptables_server.iptables-lab_lab_net [10.0.5.10] 22 (ssh) : Connection refused
iptables_server.iptables-lab_lab_net [10.0.5.10] 22 (ssh) : Connection refused
iptables_server.iptables-lab_lab_net [10.0.5.10] 22 (ssh) : Connection timed out
```
*Observation: The SSH brute force protection worked perfectly. The 5th connection was dropped (timed out).*

### The ICMP Limit Fix (Conntrack Bypass)
Because our initial ICMP rule was at Line 7, the first ping established a `conntrack` session, and all subsequent pings were instantly allowed by the `ESTABLISHED` rule at Line 1. We had to move the logic to the top of the chain to intercept packets before the state machine could accept them.

```bash
# 1. Delete the old flawed rule
iptables -D INPUT 7

# 2. Intercept under-limit pings at the very top
iptables -I INPUT 1 -p icmp --icmp-type echo-request -m limit --limit 1/s -j ACCEPT

# 3. Drop all remaining pings before they reach the ESTABLISHED rule
iptables -I INPUT 2 -p icmp --icmp-type echo-request -j DROP
```

**3. Retesting the Ping Flood**
```text
root@651f84aa8ca8:/# ping -f 10.0.5.10
PING 10.0.5.10 (10.0.5.10) 56(84) bytes of data.
............................................................................................................................................^C
--- 10.0.5.10 ping statistics ---
146 packets transmitted, 6 received, 95.8904% packet loss, time 1534ms
```
*Observation: The new architecture successfully crushed the ping flood, dropping over 95% of the packets while only letting the 1/s trickle through!*
