#!/bin/bash
# Per-hop TCP handshake latency: same-node peer (agent-b) vs cross-node peer (agent-c)
export KUBECONFIG=/etc/kubernetes/admin.conf
KC="kubectl --kubeconfig=/etc/kubernetes/admin.conf -n coloc-exp"
IPB=$($KC get pod agent-b -o jsonpath='{.status.podIP}')
IPC=$($KC get pod agent-c -o jsonpath='{.status.podIP}')
NODEB=$($KC get pod agent-b -o jsonpath='{.spec.nodeName}')
NODEC=$($KC get pod agent-c -o jsonpath='{.spec.nodeName}')
echo "b=$IPB ($NODEB) c=$IPC ($NODEC)"
$KC exec agent-a -- python3 -c "
import socket,statistics,time
def rtt(ip,port,n=60):
    ts=[]
    for _ in range(n):
        t=time.perf_counter()
        s=socket.create_connection((ip,port),3); s.close()
        ts.append((time.perf_counter()-t)*1000)
    return ts
for label,ip in (('same-node','$IPB'),('cross-node','$IPC')):
    ts=rtt(ip,9201 if ip=='$IPB' else 9202)
    ts=sorted(ts)[5:-5]
    print('%-10s mean=%.3fms p50=%.3fms stdev=%.3fms n=%d' % (label, statistics.mean(ts), statistics.median(ts), statistics.stdev(ts), len(ts)))
"
