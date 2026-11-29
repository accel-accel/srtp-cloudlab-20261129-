# evidence 索引

| 目录 | 内容 |
|---|---|
| `check-*` | 节点预检：系统版本、CPU、内存、磁盘、网络接口、工具链版本 |
| `deploy-*` | 集群部署产物：nodes/pods、Pod 网段、各节点组件版本、Flannel 清单 |
| `boutique-deploy-*` | 部署清单、实际落点（`actual-placement.json`）、跨节点 RPC 统计 |
| `boutique-verify-*` | 落点断言结果 |
| `boutique-smoke-*` | 冒烟测试与跨节点 RPC 计数 |
| `boutique-run-*` | 压测原始数据：`raw.csv`、locust `stats.json`、`summary.csv`、`meta.json` |
| `netem-run-*` | 延迟注入标定：`RTT_VERIFIED` 记录实测 RTT 与目标值一致 |
| `ax-*` | Agent Executor：安装、策略、存储、部署、验证（含失败日志） |

判定标记：`SUCCESS` 为空文件，表示该步骤全部断言通过；`VALIDATED` 表示数据通过校验。
