# Mission 7: Persistence

## The Mission
`iptables` rules live entirely in kernel memory. If a server reboots, all firewall rules are permanently lost. The mission is to export the complete state of the firewall to a file, simulate a catastrophic wipe of all rules and chains, and then instantly restore the firewall from the backup.

## The Solution (Commands Executed)

### On the Server (`10.0.5.10`)
```bash
# 1. Create the Backup
iptables-save > rules.v4

# 2. Simulate the Disaster (Wipe everything)
iptables -F
iptables -t nat -F
iptables -t mangle -F
iptables -X

# 3. The Phoenix (Instant Recovery)
iptables-restore < rules.v4
```

## Execution Logs & Output

**1. The Disaster & Verification (Server: `10.0.5.10`)**
```text
root@d82be795570e:/# iptables-save > rules.v4
root@d82be795570e:/# iptables -F
root@d82be795570e:/# iptables -t nat -F
root@d82be795570e:/# iptables -t mangle -F
root@d82be795570e:/# iptables -X          
root@d82be795570e:/# iptables -L -n -v --line-numbers
Chain INPUT (policy DROP 14 packets, 912 bytes)
num   pkts bytes target     prot opt in     out     source               destination         

Chain FORWARD (policy DROP 0 packets, 0 bytes)
num   pkts bytes target     prot opt in     out     source               destination         
```
*Observation:* All tables (`filter`, `nat`, `mangle`) were completely emptied, and custom chains (`LOG_AND_DROP`) were destroyed. 

**2. The Recovery**
```text
root@d82be795570e:/# iptables-restore < rules.v4 
root@d82be795570e:/# iptables -L -n -v --line-numbers
Chain INPUT (policy DROP 0 packets, 0 bytes)
num   pkts bytes target     prot opt in     out     source               destination         
1        0     0 ACCEPT     icmp --  *      *       0.0.0.0/0            0.0.0.0/0            icmptype 8 limit: avg 1/sec burst 5
...
10       0     0 LOG_AND_DROP  all  --  *      *       0.0.0.0/0            0.0.0.0/0           
...
```

### Observation Summary
The backup file successfully captured the exact state of all tables, all custom chains, and all complex tracking modules. When piped back into `iptables-restore`, the kernel instantly rebuilt the architecture perfectly. Disaster recovery is proven and fully functional.
