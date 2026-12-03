# srtp-cloudlab-20261129

东南大学 SRTP 项目 · 第二阶段实验记录（2026-11-29，CloudLab）

本仓库保存 **一次 3 小时窗口内的完整实验证据**：多节点 Kubernetes 集群搭建、
Google Online Boutique 的 co-location 延迟对照测量、以及 Agent Executor 的部署与失败分析。
代码本身在另一个仓库，这里只放数据、证据和结论。

---

## 一句话结论

在 10 ms 附加网络延迟、3 节点真机条件下，把 Online Boutique 的微服务从"分散在两台节点"
改为"集中到同一节点"，端到端延迟下降 **59%–82%**，跨节点 RPC 从 13/12/37 次降到 0/0/8 次。

---

## 实验环境

| 项 | 值 |
|---|---|
| 平台 | CloudLab（Wisconsin），profile `small-lan` |
| 节点 | 3 × `c220g5`，各 40 逻辑 CPU / 约 187 GiB RAM |
| 系统 | Ubuntu 22.04.2 LTS，kernel 5.15.0-203 |
| Kubernetes | v1.37.1（kubeadm，1 control-plane + 2 worker） |
| 容器运行时 | containerd 2.2.6 |
| CNI | Flannel v0.28.10（host-gw） |
| 网络 | 实验网 10.10.1.1–3 / 25，跨节点 RTT 由 `tc netem` 附加 10 ms 并实测标定 |
| 应用 | Google Online Boutique（12 个微服务 + locust 压测） |

> 时间说明：本实验窗口为 2026-11-29 11:29 – 23:29（UTC+8）。节点在窗口结束后被回收，
> 主机名与 IP 均为一次性分配。

---

## 1. 集群搭建（Task 4）

kubeadm 1 control-plane + 2 worker，6 分钟内三节点 `Ready`，跨节点 Pod 连通性验证通过
（`cl-verify-*`，node1 ↔ node2 condition met）。

**结论：Kubernetes 1.37.1 可在 Ubuntu 22.04 上正常运行**（队友此前只在 24.04 上验证过）。

## 2. co-location 延迟测量（Task 5）

### 方法

- `netem` 在每个节点的实验网卡上注入 10 ms 延迟，并用 RTT 实测校验后才允许开始测量
  （脚本强制要求 `RTT_VERIFIED` 与 `--delay` 一致，否则拒绝运行）。
- locust 5 并发、20 s 预热、120 s 测量、每个业务类 1 轮，失败率全部为 0。
- 两种布局各跑一轮：`spread`（微服务分散在 node1/node2）与 `colocate`（全部集中到 node1，
  locust 与 frontend 同节点）。

### 结果

| 业务类 | spread avg | colocate avg | 变化 | spread p95 | colocate p95 | N |
|---|---|---|---|---|---|---|
| BrowseProduct | 150.4 ms | 34.1 ms | **−77.3%** | 194.6 | 82.1 | 519 / 593 |
| ViewCart | 131.4 ms | 24.0 ms | **−81.7%** | 134.5 | 27.5 | 525 / 589 |
| Checkout | 411.9 ms | 167.8 ms | **−59.3%** | 453.9 | 262.4 | 438 / 542 |

跨节点 RPC 计数同步下降：13 → 0、12 → 0、37 → 8，证明布局确实生效。

### 与 11-24 先导实验的对照

spread 基线在 2% 以内复现了先导实验的数字；colocate 侧 ViewCart、Checkout 差距 < 3%；
**BrowseProduct 偏差较大**（34.1 vs 49.8 ms），可能源于单轮样本与 locust 同机的 CPU 争抢，
需要多轮重复才能定论。

## 3. Agent Executor（Task 6）

部署成功：Substrate v1.0.0、ax-server v0.4.0-rc.1、PostgreSQL、RustFS 全部 Running；
两个 WorkerPool（`ax-workers` → node1，`cloudlab-node2` → node2）各 1/1 Ready。

运行失败，且**与镜像无关**：

```
while composing "guest" rootfs: while mounting overlay rootfs at
  /var/lib/ate/actors/<uid>/bundles/guest/rootfs:
  while creating overlay superblock: invalid argument
```

排除实验：
1. 官方 `ax-task-runner` → ghcr 匿名拉取 403（与本地网络无关，三节点一致）；
2. `python:3.12-slim@sha256:5b5fe805…`（4 层）→ 同一 EINVAL；
3. `busybox@sha256:a7dbc319…`（1 层，队友在 24.04 上验证可用）→ **同样 EINVAL**。

环境差异：本次 22.04 / kernel 5.15 / 根文件系统 **ext3**；队友通过的环境是 24.04 / 6.8 / ext4。
在节点上手工 `mount -t overlay` 可以成功，失败只发生在 atelet 组装 guest rootfs 的组合场景，
推测与内核 5.15 的 overlay 能力或 ext3 的 32 位 inode 有关（未证实）。

**结论：Task 6 的"部署"在 22.04 上成立，"运行任务"不成立；下次应直接选 Ubuntu 24.04 镜像。**

---

## 目录结构

```
docs/
  tonight-2026-11-29.md        当晚完整过程记录（含排障过程与结论）
  measurements-2026-11-29.md   测量结果、与先导实验的对照、复现命令
evidence/
  check-*                      节点预检（系统、CPU、内存、磁盘、网络）
  deploy-*                     集群部署与跨节点连通性验证
  boutique-deploy-*            部署清单与落点核验（actual-placement.json）
  boutique-verify-* / smoke-*  落点断言与跨节点 RPC 统计
  boutique-run-*               三轮测量原始数据（raw.csv / stats.json / summary.csv）
  netem-run-*                  延迟注入的标定证据（RTT_VERIFIED）
  ax-*                         Agent Executor 部署、策略、存储、验证现场
```

每个证据目录里的 `SUCCESS` 是脚本在所有断言通过后写的空文件；`VALIDATED` 表示数据通过校验。

## 复现

```bash
git clone <code-repo>    # 脚本在代码仓库的 cloudlab/ 下
cp cloudlab/config/nodes.example.env cloudlab/config/nodes.env   # 填三台节点
bash cloudlab/scripts/deploy-cluster.sh
cd cloudlab/online-boutique
python3 experiment.py deploy --placement spread && python3 experiment.py verify --placement spread
python3 netem.py run --delay 10 -- bash run-all-classes.sh
```

## 结果索引

| 日期 | 主题 | 关键数字 |
|---|---|---|
| 2026-11-29 | boutique co-location（微服务） | 10ms 附加延迟下 colocate 比 spread 低 59–82% |
| 2026-12-01 | AX 在 Ubuntu 24.04 上跑通、三角色流水线 | 两个 task 均 runtime-ok，分落 node1/node2 |
| 2026-12-02 | agent co-location 阶梯 | 0/1/5/10ms → −2.8/−5.9/+4.7/**+7.3%** |
| 2026-12-03 | 落点断言 + 随机化重复 | **+4.2%（p=0.0017，n=6/9）**；真模型下方向反转 |

## 当前状态

- 任务 4（多节点 K8s）、任务 6（多节点 Agent Executor）在本仓库脚本下可 12 分钟重建；
- 任务 7（数据分析多智能体）已用 prompt 驱动的三角色流水线实现，真模型与 mock 均可运行；
- 任务 8（agent co-location）已有统计显著的测量结果，但落点靠 worker 池间接控制，
  AX v0.4.0-rc.1 不暴露 nodeSelector。

## 未完成

- 落点没有硬亲和证据，只能证明"两个 agent 落在不同物理机"；
- 应用层开销（HTTP + atenet 代理）远大于网络跳变，收益占比被压到 4%；
- 未在更重的 agent 工作负载下验证收益是否随通信频率上升。
