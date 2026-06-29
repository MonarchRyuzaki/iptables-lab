# Mission 6: User-Defined Chains & Logging

## The Mission
Organize the firewall by creating a custom subroutine chain called `LOG_AND_DROP`. Instead of relying on the default `DROP` policy to silently kill unmatched packets, redirect them to this custom chain so they can be logged to `syslog` before being discarded.

## The Solution (Commands Executed)

### On the Server (`10.0.5.10`)
```bash
# 1. Create a brand new Custom Chain
iptables -N LOG_AND_DROP

# 2. Add the Logging Rule to our Custom Chain
iptables -A LOG_AND_DROP -j LOG --log-prefix "FW-DROP: "

# 3. Add the Drop Rule to our Custom Chain
iptables -A LOG_AND_DROP -j DROP

# 4. The Jump: Catch all leftover traffic at the bottom of the INPUT chain
iptables -A INPUT -j LOG_AND_DROP
```

## Execution Logs & Output

**1. Verification (Server: `10.0.5.10`)**
```text
root@d82be795570e:/# iptables -L LOG_AND_DROP -n -v --line-numbers
Chain LOG_AND_DROP (1 references)
num   pkts bytes target     prot opt in     out     source               destination         
1        2   120 LOG        all  --  *      *       0.0.0.0/0            0.0.0.0/0            LOG flags 0 level 4 prefix "FW-DROP: "
2        2   120 DROP       all  --  *      *       0.0.0.0/0            0.0.0.0/0           
```

## SRE Testing & Observations

**1. Generating Invalid Traffic (Client)**
```text
root@3d8172455681:/# nc -zv -w 2 10.0.5.10 9999
iptables_server.iptables-lab_lab_net [10.0.5.10] 9999 (?) : Connection timed out
```

### Observation Summary
The netcat request to Port 9999 fell through all the explicit `ACCEPT` rules in the `INPUT` chain. Instead of hitting the invisible default `DROP` policy, it was caught by the `LOG_AND_DROP` jump at Line 10. The `LOG_AND_DROP` chain counters incremented, proving the packet successfully triggered the `LOG` subroutine before being explicitly `DROP`ped.
