# Mission 3: The NAT Table - PREROUTING (DNAT)

## The Mission
Use the `NAT` table to silently intercept incoming traffic on standard HTTP Port 80 and redirect it to a backend service running on Port 8080, without the client ever knowing.

## The Solution (Commands Executed)
```bash
# 1. DNAT Rule: Intercept Port 80 and rewrite destination to 8080
iptables -t nat -A PREROUTING -p tcp --dport 80 -j DNAT --to-destination :8080

# 2. Firewall Rule: Allow the post-translation packet through the INPUT trapdoor
iptables -A INPUT -p tcp --dport 8080 -j ACCEPT

# 3. Spin up the backend server
python3 -m http.server 8080 &
```

## Execution Logs & Output

**1. Injecting Rules & Verification (Server: `10.0.5.10`)**
```text
root@d82be795570e:/# iptables -t nat -A PREROUTING -p tcp --dport 80 -j DNAT --to-destination :8080
root@d82be795570e:/# iptables -A INPUT -p tcp --dport 8080 -j ACCEPT
root@d82be795570e:/# python3 -m http.server 8080 &
[1] 3139
Serving HTTP on 0.0.0.0 port 8080 (http://0.0.0.0:8080/) ...

root@d82be795570e:/# iptables -t nat -L -v -n
Chain PREROUTING (policy ACCEPT 0 packets, 0 bytes)
 pkts bytes target     prot opt in     out     source               destination         
    0     0 DNAT       tcp  --  *      *       0.0.0.0/0            0.0.0.0/0            tcp dpt:80 to::8080
```

## SRE Testing & Observations

**1. Testing Port 80 from the Client (`10.0.5.20`)**
```text
root@651f84aa8ca8:/# curl 10.0.5.10
<!DOCTYPE HTML>
...
<h1>Directory listing for /</h1>
...
```
*Server Output:*
```text
10.0.5.20 - - [29/Jun/2026 16:49:35] "GET / HTTP/1.1" 200 -
```

### Observation Summary
The DNAT architecture was highly successful. The client generated a request to Port 80. The `PREROUTING` hook caught it and rewrote the header to `8080`. The kernel routing engine then passed it to the `INPUT` chain, where our explicit `8080` firewall rule allowed it through to the Python process. The Python log clearly showed the request, proving the illusion was seamless.
