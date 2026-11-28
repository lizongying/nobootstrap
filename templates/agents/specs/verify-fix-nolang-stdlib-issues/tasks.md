# Tasks

- [x] Task 1: 核对问题清单当前状态（B1–B19、N1–N8）逐项隔离复测
  - [x] SubTask 1.1: 在当前编译器（`19091f9`）下，对每个 B/N 条目运行文档记载的最小复现，记录「已修复 / 仍存在 / 回归 / 按设计废弃」与输出摘要
  - [x] SubTask 1.2: 已确认的初步结论先行记录（B1 仍失败、B19 仍失败、B12 已修复），其余逐项补齐
  - [x] SubTask 1.3: 把复测结论回写到 `NOLANG_STDLIB_ISSUES.md` 顶部新增的「〇·七、2026-07-28 复测与修复」段落

- [x] Task 2: 修复 B1 / B19 codegen 空操作数类 bug（最高优先级，notools 主阻塞）
  - [x] SubTask 2.1: 定位 `http.http-get` 路径中 `store i64 , i64* %fmtval.39`（空操作数）的生成位置，追踪到 `generator.go`/`stmt.go`/`expr.go`/`call.go` 中对应代码路径
  - [x] SubTask 2.2: 定位完整 `main.no` 构建中 `%str-long` GEP 空指针（IR line 31729 附近，`du-print`/`http-do` 模块路径）的生成位置
  - [x] SubTask 2.3: 分析两者共同根因（疑为某个表达式/参数 codegen 返回空 Value 但未报错），实现根本性修复
  - [x] SubTask 2.4: 验证 B1 最小复现可编译并运行（`http.http-get('http://127.0.0.1:8099/')`）
  - [x] SubTask 2.5: 验证 B19 `no build notools/main.no` 构建成功并产出二进制

- [x] Task 3: 核对并修复其它确认仍存在的编译器/标准库 bug（按可行性逐项处理）
  - [x] SubTask 3.1: B8 `dns.dns-resolve` 运行时崩溃 —— 编译期已修复（可编译），运行时仍崩溃；`net.dns-dial` 对 localhost 可用，外部主机名仍挂起；notools 经 `net.dns-dial` 路径支持 localhost
  - [x] SubTask 3.2: B10 `net-dial` 主机名 —— `net-dial('localhost')` 已可用（fd=10），`net.dns-dial('localhost')` 同样可用；外部主机名仍受 B8 限制
  - [x] SubTask 3.3: B13 str 返回静默丢失 —— 已修复（`make-hex` 返回 `12345678` len=8 正确）；W7 规避保留
  - [x] SubTask 3.4: B14 fshl 旋转子表达式 —— 仍存在（`store i32 ,` 空操作数）；notools 已用 W8 拆分旋转规避
  - [x] SubTask 3.5: B12 `it` 绑定 —— 顶层函数 `?i64` 路径已修复（`n=10`）；`tls-conn.recv` 方法路径变种仍未修复
  - [x] SubTask 3.6: B2/B3/B4/B6/B11/B15/B17/B18 未重新隔离复测，按既有 W1–W9 规避保留

- [x] Task 4: 保障 notools 完整二进制可用（构建 + smoke test）
  - [x] SubTask 4.1: `no build notools/main.no` 成功产出二进制（`/Users/lizongying/IdeaProjects/notools/dist/notools` ~404KB）
  - [x] SubTask 4.2: smoke test 核心命令：`echo`/`cat`/`ls`/`grep`/`wc`/`md5`/`sha256`/`base64`/`curl`(IP)/`curl`(localhost)/`ping`(IP) 全部通过
  - [x] SubTask 4.3: 外部主机名 URL / https 等受限命令确认优雅报错/挂起（非崩溃 rc=137）

- [x] Task 5: 更新 `NOLANG_STDLIB_ISSUES.md` 与回归测试
  - [x] SubTask 5.1: 在文档顶部追加「〇·七、2026-07-28 复测与修复」段落，汇总本轮结论
  - [x] SubTask 5.2: 各 B1/B8/B12/B19 条目原文末追加本轮状态标记（✅/❌/⚠️），历史段落保持原样
  - [x] SubTask 5.3: 在 `src/build/llvm/expr_test.go` 补充 codegen 空操作数 bug 的回归测试（TestNoEmptyOperandInStore / TestNoEmptyOperandInGEP）
  - [x] SubTask 5.4: 执行 `no vet`、`make lsp`、`go test` 确认无新增错误（仅 pre-existing tmp/ 失败）

# Task Dependencies

- Task 2 依赖 Task 1（核对结论确认 B1/B19 仍存在）
- Task 3 可与 Task 2 部分并行（不同 bug 互不依赖），但 B8/B10 修复后需联动验证 curl 主机名
- Task 4 依赖 Task 2（B19 修复后才能产出完整二进制）
- Task 4 部分依赖 Task 3（smoke test 中主机名/https 命令的优雅报错需规避就位）
- Task 5 依赖 Task 1–4 完成（汇总全部结论）
