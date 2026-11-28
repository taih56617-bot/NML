# NML 监控界面基础状态（2026-11-28）

本表只记录健康、节点、状态、日志、移动布局和按钮连接的可复核结果。未连接服务器的项目保持待验证。

| 项目 | 基础状态 | 验证依据 |
| --- | --- | --- |
| 页面 9 个按钮的点击绑定 | 已验证（静态） | `node tests/monitoring-ui.test.js`，9/9 有处理函数 |\n| 其他按钮请求桥接 | 已验证（隔离模拟） | `node tests/button-bridge-mock.test.js`：5 个 POST 映射、2 个本地委托及响应日志通过；`fetch` 全部拦截，未发送网络请求 |
| 12 个前端 API 路径 | 已核对（静态） | 路径字符串存在于归档的 `nml-server-bin`；`nm` 另确认 `handleHealth`、`handleStatus`、`handleNodes`、`handleBrainState` 符号；这不证明服务可用 |
| 健康接口异常内容 | 已验证（本地模拟） | 7 种响应通过，异常 JSON/网页不会显示为在线 |
| 节点实时返回 0/0 | 已验证（本地模拟） | 不再回退显示旧的 10/10 |
| 手机日志滚动与文字选择 | 已修改（待手机实测） | 移动样式设为顶部排列、可滚动、可选择 |
| 日志接口内容显示 | 已验证（本地模拟） | 后端文字按纯文本写入，不把返回内容当 HTML 执行 |
| 解压出的 Go 二进制本地启动 | 已验证（本地及服务器临时实例） | 仅监听临时回环端口；服务器端脚本输出 `PASS`，测试进程已退出 |
| 前后端只读桥接 | 已验证（本地及服务器临时实例） | 首页及 `/api/health`、`/api/status`、`/api/nodes`、`/api/brain_state` 均返回 200 且格式符合页面预期 |
| 节点统计口径 | 待核实 | 两处测试均显示 `/api/status` 的 `nodes_total=9`、`/api/nodes` 返回 10 项；列表中有一个 `local:true` 节点，差值可能来自本机计数口径，暂不当作在线证明 |
| 当前服务器 `/api/health` | 已验证（服务器回环） | 服务器终端 `systemctl is-active` 返回 `active`，`GET http://127.0.0.1:9999/api/health` 返回 200、`{"ok":true,"ts":1795866533}`；仅证明本机服务健康 |
| 当前服务器 `/api/status`、`/api/nodes`、`/api/brain_state` | 待服务器验证 | 未获取线上响应 |
| 按钮到真实后端的完整请求与响应 | 待服务器验证 | 61 为控制端，63 为目标机；隔离模拟已通过，不代表真实后端或目标机的行为 |
| Go 后端源码修复 | 待源码 | 现有归档包含 `nml-server-bin`，未包含对应 `.go` 源码 |
| 当前版本线上部署及手机端实测 | 待服务器验证 | 仓库变更已提交，未确认服务器已加载 |

运行本地检查：`node tests/monitoring-ui.test.js` 与 `node tests/button-bridge-mock.test.js`。二进制只读接口检查：`tests/read-only-contract.sh /path/to/nml-server-bin /path/to/ml-web`。这些检查不触发按钮的状态改变操作。
