# Tasks

- [x] Task 1: 修改 hashmap-str-tmpl 实现墓碑机制与容器类型支持
  - [x] SubTask 1.1: 修改 `remove` — 设 `occ[idx] = 2`，移除 `.keys[idx].len = 0` 和 `.vals[idx] = 0`
  - [x] SubTask 1.2: 修改 `get` — 探测循环条件改为 `(.occ[idx] != 0)`
  - [x] SubTask 1.3: 修改 `put` — 探测时记录首个墓碑槽位，未找到 key 时优先复用墓碑；复用时由编译器自动释放旧堆值
  - [x] SubTask 1.4: 修改 `init` — 移除 `.vals[i] = 0`（依赖 zeroinitializer）
  - [x] SubTask 1.5: 修改 `clear` — 移除 `.vals[i] = 0`，仅设 `occ[i] = 0` 和 `size = 0`

- [x] Task 2: 修改 hashmap-int-tmpl 实现墓碑机制与容器类型支持
  - [x] SubTask 2.1: 修改 `remove` — 设 `occ[idx] = 2`，移除 `.keys[idx] = 0` 和 `.vals[idx] = 0`
  - [x] SubTask 2.2: 修改 `get` — 探测循环条件改为 `(.occ[idx] != 0)`
  - [x] SubTask 2.3: 修改 `put` — 同 str 模板，记录墓碑并优先复用
  - [x] SubTask 2.4: 修改 `init` — 移除 `.vals[i] = 0`
  - [x] SubTask 2.5: 修改 `clear` — 移除 `.vals[i] = 0`

- [x] Task 3: 修改 hashmap-bool-tmpl（无探测，仅清理 vals 赋值）
  - [x] SubTask 3.1: 修改 `remove` — 设 `occ[idx] = 2`，移除 `.keys[idx] = false` 和 `.vals[idx] = 0`
  - [x] SubTask 3.2: 修改 `put` — `occ == 2` 时视为可复用（同新插入）
  - [x] SubTask 3.3: 修改 `init` — 移除 `.vals[i] = 0`
  - [x] SubTask 3.4: 修改 `clear` — 移除 `.vals[i] = 0`

- [x] Task 4: 编写测试用例验证墓碑机制与容器类型值
  - [x] SubTask 4.1: 墓碑探测链测试 — put A/B/C（同哈希），remove B，get C 应成功
  - [x] SubTask 4.2: 墓碑复用测试 — put/remove/put 同一槽位，验证旧值释放
  - [x] SubTask 4.3: 容器类型值测试 — `m [str]str`，put/get/remove 验证堆值正确管理（深拷贝）
  - [x] SubTask 4.4: 运行 mem-safety/map-key-leak.no 确保无回归

- [x] Task 5: 修复 `expr.go` 内联数组元素赋值的深拷贝问题
  - [x] SubTask 5.1: 在 `generateAssignExpression` 的 `IndexExpression` 分支（内联数组 `[N x T]` 路径），当 `llvmElemType` 为 `%str-long`/`%vec`/`%arr`/用户 struct 时，调用 `emitDeepClone` 生成深拷贝代码（同时已在 `generateStructFieldIndexAssign` 完成相同修复）
  - [x] SubTask 5.2: 在深拷贝前对槽位旧值执行 `emitElementFree`（带 len==0 守卫，避免 free 垃圾指针）
  - [x] SubTask 5.3: 用 `tests/mem-safety/minimal-str-map2.no` 验证 `m [str]str` 仅 put 不再 double-free（同时修复 `stmt.go` 中 MapType 声明未对结构体 zeroinitializer 导致 vals[i].len 含栈垃圾的问题）
  - [x] SubTask 5.4: 用 `tests/mem-safety/map-tombstone.no` 的 `test-str-values` 验证 put/get/remove 完整流程

- [x] Task 6: 编译验证
  - [x] SubTask 6.1: `make no` 编译成功
  - [x] SubTask 6.2: `./bin/no vet src/std` 无新增错误
  - [x] SubTask 6.3: 运行 mem-safety 测试套件无回归（deep-clone/deep-free-str/deep-free-nested-vec/reassign-leak/option-heap-leak/map-key-leak 全部通过）

# Task Dependencies
- [Task 4] 依赖 [Task 1] [Task 2] [Task 3] 完成
- [Task 5] 依赖 [Task 1] [Task 2] [Task 3] 完成（需 map.no 已移除 vals[i]=0 才能验证深拷贝）
- [Task 6] 依赖 [Task 4] [Task 5] 完成
- [Task 1] [Task 2] [Task 3] 可并行
