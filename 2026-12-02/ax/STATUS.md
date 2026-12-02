# 进度与下一步（2026-12-02 夜）

## 今晚做成了什么

1. **agent 真的跑在 AX 沙箱里**：三角色（SQL → 分析 → 报告）prompt 循环，`cloudlab/agent-executor/agent_llm.py`。
   模型用固定 25 ms 的 mock，目的是把「模型延迟」这个变量按住，单独看通信开销。
2. **解决了 agent 之间怎么通信**：沙箱之间没有网络（每个沙箱都是 `169.254.17.2`），
   所以用 `relay.py` 做长轮询中转，agent 不暴露端口也能互相收发。
3. **打通了沙箱出网**：Gateway 规则 + 集群内 Service 名，实测 `200 hello-from-cluster`，零公网流量。
4. **做了两布局对照**：同节点 vs 跨节点，各 3 次 × 50 轮，原始数据在 `cloudlab/results/ax-coloc-20261202/`。

## 结果与为什么

| 布局 | n | 均值 | 标准差 |
| --- | --- | --- | --- |
| local（都在 node1） | 4 | 6943.7 ms | 245.8 |
| split（一个在 node2） | 3 | 6751.0 ms | 213.6 |

差 −2.78%，即「跨节点更快」——物理上不成立，是运行波动。
原因：单轮 139 ms，其中约 138.9 ms 是沙箱网络栈 + relay 固定开销，跨节点一跳只有 ~0.1 ms。
**信噪比差两个数量级，这个设计测不出 co-location 收益。**

这不等于「co-location 没用」，而是「AX 的平台开销把节点差异盖住了」。

## 明天的步骤（新实验，约 3–4 小时）

1. 起新实验（Ubuntu 24.04，3 节点），改 `cloudlab/config/nodes.env` 三个 `NODE*_SSH` 和 `EXPIRES_AT`。
2. 预检 → 集群 → AX（脚本一键，约 40 分钟，和今天一样）。
3. **加 netem 放大**：在 node1/node2 的实验网口注入 5 ms 延迟，重跑两布局。
   预期 split 每轮 +10 ms（+7%），足以盖过噪声——这和第一阶段用 netem 注入延迟是同一手法。
4. **断言落点**：在 `run_ax.py` 里记录 Task 实际所在节点，确认 split 真的是跨节点。
5. 轮数提到 200，重复 3 次。
6. （可选）把 mock 换成真模型，验证 prompt 驱动行为；需要时才建 DeepSeek key。

## 需要你做的事

- **今晚**：什么都不用做。
- **明天开工前**：建新实验，把三行 `ssh sg552@c220g5-xxxxx.wisc.cloudlab.us` 发我。
- **只在做真模型演示时**：去 platform.deepseek.com 新建一个 key（命名 `srtp-agents`），
  自己存到 `~/.deepseek-key`，不要贴聊天。

## 已知风险

- `x` 网口 netem 若误伤 SSH（走的是 128 段 eno1）——已确认不冲突，但仍会先确认 `ssh` 可用再跑。
- AX 的 Gateway 只在 Task 创建时拷贝规则，改完要重建 Task。
- 实验 05:04 自动销毁，今晚的数据已全部拉回本地并推送。
