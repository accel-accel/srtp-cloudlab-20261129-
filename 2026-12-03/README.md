# 2026-12-03 — 落点证据与随机化重复测量

对应老师任务：**任务 8（agent co-location）** 与 **任务 4/6 的可重复性**。

## 这一天做了什么

| 阶段 | 内容 | 用时 |
|---|---|---|
| A | 在全新实验上重建 K8s + AX（Ubuntu 24.04） | 12 min |
| B | 新增落点证据：每个 Task 映射到物理节点 | — |
| C | 10ms netem 下的 co-location 测量，6/9 轮，随机顺序 | 40 min |
| E | 真模型（DeepSeek）对照，2 布局 × 3 次 | 12 min |
| F | 文档与证据归档 | 15 min |

## 主要结果

10ms 附加延迟、20 轮/次、布局顺序固定随机种子：

| 布局 | n | 均值 | 标准差 |
|---|---|---|---|
| local（两个 agent 同节点） | 6 | 8271.8 ms | 91.6 |
| split（两个 agent 分居 node1/node2） | 9 | 8616.7 ms | 227.8 |

- **split − local = +344.8 ms（+4.17%）**，Welch t = 4.07，双侧 p = 0.0017
- 与 12-02 的独立实验（+7.3%，6/6 不重叠）方向一致，幅度 4–7%
- 16 轮**全部**有落点断言（`evidence/ax-coloc/*.json` 的 `placement` 字段），`local` 必同节点、`split` 必跨节点
- 有 1 轮（split，4478 ms）判定为整形未生效而剔除，理由与复核写在文档里

## 真模型对照

真模型下 completion time 由推理主导（约 1.9 s/轮），split 反而快 375 ms（n=3，噪声边缘）。结论：**真模型测不出网络收益**，测量必须用固定延迟模型，真模型只证明机制跑得通。

## 目录

- `docs/session-2026-12-03.md` — 完整记录（重建耗时、证据链、统计、与 12-02 对比、局限）
- `evidence/ax-coloc/` — 16 条每轮测量 JSON，含 `placement` 与 `valid`
- `evidence/*.log` — 真模型 6 次运行的完整输出
- `code/` — `placement.py`（落点）、`analyze4.py`（统计 + Welch 检验）、`measure_rnd2.sh`、`netem-ctl.sh`

## 尚未解决

- 落点靠两个池各 1 副本间接控制，AX v0.4.0-rc.1 不暴露 nodeSelector，没有硬亲和
- 应用层开销（HTTP + atenet 代理）仍是主导项，收益占比因此被压到 4%
