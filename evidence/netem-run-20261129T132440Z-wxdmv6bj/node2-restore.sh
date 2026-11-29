# Only remove the handle this tool owns, never arbitrary qdiscs.
if tc qdisc show dev enp94s0f0 | grep -q '^qdisc prio 7e10: root'; then
  tc qdisc replace dev enp94s0f0 root mq
fi
! tc qdisc show dev enp94s0f0 | grep -qE '7e10:|7e40:'
