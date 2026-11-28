# Map 墓碑机制与容器类型值支持 Spec

## Why

`src/std/collection/map.no` 当前存在两个缺陷：

1. **remove 破坏探测链**：`remove` 仅将 `occ[idx]` 设为 0（空），而 `get`/`contains`/`put` 的线性探测循环以 `occ == 1` 为继续条件，遇到空槽即停止。若 A→B→C 哈希到同一槽位并顺序探测，删除 B 后查找 C 会因 B 槽变空而提前终止，导致 **C 永久丢失**。

2. **容器类型值无法使用**：`init`/`clear`/`remove` 中对 `vals` 执行 `.vals[i] = 0`，当泛型 `v` 特化为 `vec`/`arr`/`str`/`struct` 等堆类型时，`0` 不是合法的容器值，导致编译错误或运行时崩溃。用户无法写 `m [str]vec` 或 `m [str]user-struct`。

## What Changes

### 墓碑机制
- **occ 字段三态化**：`0`=空（empty）、`1`=占用（occupied）、`2`=墓碑（tombstone）
- **remove**：设 `occ[idx] = 2`，不清理 `keys[idx]`/`vals[idx]`（保留旧值，供 put 复用时由编译器自动释放）
- **get/contains**：线性探测循环条件改为 `occ != 0`，跳过墓碑（occ==2）继续探测，遇到空槽（occ==0）才终止
- **put**：探测时跳过墓碑继续查找相同 key；记录探测链上第一个墓碑槽位，若未找到相同 key 则优先复用墓碑槽位（复用时 `.keys[idx] = key`/`.vals[idx] = val` 由编译器自动释放旧堆值）
- **for-each**：仅遍历 `occ == 1` 的槽位（墓碑跳过）— 现有逻辑已满足，无需修改

### 容器类型值支持
- **init**：移除 `.vals[i] = 0`，依赖编译器 zeroinitializer 初始化内联数组字段
- **clear**：移除 `.vals[i] = 0`，仅设 `occ[i] = 0` 和 `size = 0`；vals 中的堆值在 map 生命周期结束时由 `emitInlineArrayFieldFree` 递归释放，或由后续 put 赋值时释放
- **remove**：移除 `.vals[idx] = 0` 和 `.keys[idx].len = 0`/`.keys[idx] = 0`/`.keys[idx] = false`，仅设 `occ[idx] = 2`
- **put**：`.vals[idx] = val` 和 `.keys[idx] = key` 由编译器在赋值时自动处理堆类型
  - **关键修复**：现有 codegen 对 `IndexExpression` 赋值（`.vals[idx] = val`）只做浅拷贝（直接 store `%str-long` struct，含 data 指针），导致源变量与数组槽位共享堆数据 → 作用域结束时 double-free
  - 需在 `expr.go` 的 `generateAssignExpression` 中，对内联数组元素赋值添加深拷贝逻辑：调用 `emitDeepClone` 克隆 `%str-long`/`%vec`/`%arr`/用户 struct 的堆数据
  - 同时在赋值前释放槽位旧堆值（仅在槽位曾被占用时，避免 free 垃圾指针）

### 影响范围
- 三个模板均需修改：`hashmap-str-tmpl`、`hashmap-int-tmpl`、`hashmap-bool-tmpl`
- bool 模板无线性探测（直接索引），墓碑机制不适用，仅需移除 vals/keys 的 `= 0` 清理

## Impact

- **Affected specs**：
  - `add-map-generics`（泛型模板基础，本 Spec 在其之上修复语义）
- **Affected code**：
  - `src/std/collection/map.no`（修改三个模板的 remove/get/put/init/clear 方法）
  - `src/build/llvm/expr.go`（`generateAssignExpression` 的 `IndexExpression` 分支：为内联数组元素赋值添加深拷贝与旧值释放）
- **不受影响**：
  - `emitInlineArrayFieldFree`（已实现，用于 map 生命周期结束时的递归释放）
  - MapType 特化机制（`hashmap-{K}-{V}` 命名不变）

## ADDED Requirements

### Requirement: occ 字段三态语义

occ 字段 SHALL 使用三个值表示槽位状态：`0`=空、`1`=占用、`2`=墓碑。

#### Scenario: 空槽
- **WHEN** 槽位从未被插入或已通过 clear 重置
- **THEN** `occ[idx] == 0`，表示可插入新元素

#### Scenario: 占用
- **WHEN** 槽位存有活跃键值对
- **THEN** `occ[idx] == 1`，get/for-each 应处理该槽位

#### Scenario: 墓碑
- **WHEN** 槽位曾通过 remove 删除
- **THEN** `occ[idx] == 2`，get 探测应跳过，put 可复用

### Requirement: remove 标记墓碑

`remove` 方法 SHALL 将目标槽位的 `occ` 设为 2（墓碑），不清理 `keys`/`vals` 字段。

#### Scenario: 删除存在的 key
- **WHEN** 调用 `m.remove('foo')` 且 'foo' 存在于槽位 idx
- **THEN** `occ[idx] = 2`，`keys[idx]`/`vals[idx]` 保持原值，`size` 减 1，返回 `removed = true`

#### Scenario: 删除不存在的 key
- **WHEN** 调用 `m.remove('bar')` 且 'bar' 不存在
- **THEN** 无槽位变更，返回 `removed = false`

#### Scenario: 删除后探测链不断裂
- **WHEN** A→B→C 探测链中删除 B 后查找 C
- **THEN** get 跳过 B 的墓碑，继续探测找到 C

### Requirement: get/contains 跳过墓碑

`get` 和 `contains` 的线性探测循环 SHALL 以 `occ != 0` 为继续条件，遇到墓碑（occ==2）时跳过继续探测。

#### Scenario: 跳过墓碑查找
- **WHEN** 槽位 idx 为墓碑，idx+1 为目标 key
- **THEN** 跳过 idx，继续探测 idx+1，找到目标 key

#### Scenario: 遇空槽终止
- **WHEN** 探测遇到 `occ == 0` 的空槽
- **THEN** 终止查找，返回未找到（nil/false）

### Requirement: put 复用墓碑槽位

`put` 方法 SHALL 在探测时记录第一个遇到的墓碑槽位；若未找到相同 key，优先复用墓碑槽位插入。

#### Scenario: 复用墓碑
- **WHEN** 探测链上有墓碑 idx_t，且未找到相同 key，探测到空槽 idx_e
- **THEN** 在 idx_t（墓碑）插入新键值对，`occ[idx_t] = 1`，`size` 加 1

#### Scenario: 无墓碑时用空槽
- **WHEN** 探测链上无墓碑，未找到相同 key，探测到空槽 idx_e
- **THEN** 在 idx_e 插入新键值对，`occ[idx_e] = 1`，`size` 加 1

#### Scenario: 更新已存在 key
- **WHEN** 探测找到 occ==1 且 key 匹配的槽位
- **THEN** 更新 vals[idx]，size 不变，返回 `is-new = false`

#### Scenario: 复用墓碑时释放旧值
- **WHEN** 复用墓碑槽位 idx_t，vals[idx_t] 含旧堆值（如 vec/str）
- **THEN** `.vals[idx_t] = val` 由编译器自动 free 旧堆值并 store 新值

### Requirement: 容器类型值初始化

`init` 方法 SHALL 不对 `vals` 字段执行 `= 0` 赋值，依赖编译器 zeroinitializer 初始化内联数组。

#### Scenario: 标量值特化
- **WHEN** v 特化为 i64
- **THEN** vals 字段由编译器 zeroinitializer 初始化为全 0，行为与旧版一致

#### Scenario: 容器值特化
- **WHEN** v 特化为 vec/struct
- **THEN** vals 字段由编译器 zeroinitializer 初始化为空容器，无 `= 0` 赋值错误

### Requirement: clear 不清理 vals

`clear` 方法 SHALL 仅设 `occ[i] = 0` 和 `size = 0`，不执行 `.vals[i] = 0`。

#### Scenario: clear 后堆值释放
- **WHEN** 调用 `m.clear()`，vals 中含堆值
- **THEN** occ 全部置 0，vals 堆值在 map 生命周期结束时由 emitInlineArrayFieldFree 释放，或由后续 put 赋值时释放

### Requirement: 内联数组元素赋值深拷贝

`generateAssignExpression` 处理 `IndexExpression` 赋值（如 `.vals[idx] = val`）时，当目标元素类型为堆类型（`%str-long`/`%vec`/`%arr`/用户 struct）SHALL 执行深拷贝：分配新堆缓冲区，复制源数据，确保源变量与目标槽位不共享堆指针。

#### Scenario: str 值 put 不共享 data
- **WHEN** 执行 `m.put('k', 'v')`，vals 元素类型为 `%str-long`
- **THEN** `.vals[idx] = val` 执行深拷贝：malloc 新 buffer 复制 'v'.data，store 新 `%str-long`（含新 data 指针、len、cap）到 vals[idx]
- **AND** map 作用域结束时 free 新 buffer，源变量 'v' 退出作用域时 free 原 buffer，无 double-free

#### Scenario: 复用墓碑时释放旧值
- **WHEN** 墓碑槽位 idx_t 的 vals[idx_t] 含旧 `%str-long`（len > 0），执行 `.vals[idx_t] = val` 复用槽位
- **THEN** 赋值前 free 旧 `%str-long` 的 data buffer，再深拷贝新 val

#### Scenario: 未占用槽位不 free
- **WHEN** 槽位 idx_e 为空（occ==0），vals[idx_e] 为 zeroinitializer（len=0, data=垃圾值）
- **THEN** 赋值时不 free 旧值（len==0 守卫跳过），直接深拷贝新 val

#### Scenario: 标量值不受影响
- **WHEN** vals 元素类型为 i64/bool 等标量
- **THEN** 直接 store，不调用深拷贝逻辑

## MODIFIED Requirements

### Requirement: hashmap-str-tmpl.remove

修改 `hashmap-str-tmpl.remove`：仅设 `occ[idx] = 2`，移除 `.keys[idx].len = 0` 和 `.vals[idx] = 0`。

### Requirement: hashmap-str-tmpl.get

修改 `hashmap-str-tmpl.get`：探测循环条件改为 `(.occ[idx] != 0)`。

### Requirement: hashmap-str-tmpl.put

修改 `hashmap-str-tmpl.put`：探测时记录首个墓碑，未找到 key 时优先复用墓碑槽位。

### Requirement: hashmap-str-tmpl.init / clear

修改 `hashmap-str-tmpl.init` 和 `hashmap-str-tmpl.clear`：移除 `.vals[i] = 0`。

### Requirement: hashmap-int-tmpl（同 str 模板修改）

对 `hashmap-int-tmpl` 的 remove/get/put/init/clear 应用相同修改。

### Requirement: hashmap-bool-tmpl（无探测，仅清理）

`hashmap-bool-tmpl` 无线性探测，remove 仅设 `occ[idx] = 2`，init/clear 移除 `.vals[i] = 0`。get/put 因直接索引，墓碑不影响查找（但 put 时 occ==2 应视为可复用）。
