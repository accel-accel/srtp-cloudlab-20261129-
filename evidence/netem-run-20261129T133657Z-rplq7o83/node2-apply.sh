# Private experiment NIC only. Replaces default mq; changes queuing, never addresses/routes.
tc qdisc replace dev enp94s0f0 root handle 7e10: prio bands 4 priomap 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0
tc qdisc add dev enp94s0f0 parent 7e10:4 handle 7e40: netem delay 5.0ms
tc filter add dev enp94s0f0 parent 7e10: protocol ip prio 1 u32 match ip dst 10.244.1.0/24 flowid 7e10:4
