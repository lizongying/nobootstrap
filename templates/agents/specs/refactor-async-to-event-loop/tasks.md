# Tasks

- [x] Task 1: 删除 pthread 依赖，新增事件循环运行时声明
  - [x] `src/build/llvm/decl.go`：删除 `pthread_create`/`pthread_join` declare
  - [x] 新增事件循环原语 define（LLVM IR 内联实现）：`@nolang_async_enqueue`/`@nolang_async_wait`/`@nolang_async_run`/`@nolang_async_yield`/`@nolang_async_done`
  - [x] `src/build/builder.go`：删除 Windows `-lwinpthread`

- [x] Task 2: 重定义 %task 类型
  - [x] `src/build/llvm/generator.go`：`%task = type { i8*, i8*, i1 }`（coro_state_ptr, result_ptr, done）
  - [ ] 更新所有引用 %task 字段的 GEP index（在 Task 5/6 重写时一并处理）

- [x] Task 3: 实现事件循环运行时（LLVM IR 内联实现）
  - [x] 在 `src/build/llvm/decl.go` 中用 LLVM IR define 实现就绪队列、等待表、enqueue/wait/yield/done/run
  - [x] 就绪队列：`@nolang_ready_q`（256 环形缓冲区）+ head/tail 索引
  - [x] 等待表：`@nolang_waiters`（task 指针低 8 位索引 → waiter 指针）
  - [x] `nolang_async_run`：事件循环主函数，从 task 取 coro_state → 取 resume_fn → 间接调用

- [ ] Task 4: 实现 async 函数状态机变换（编译器核心）
  - [ ] `src/build/llvm/stmt.go` 新增 `transformAsyncFunction` pass：
    - 识别 `-async` 后缀函数
    - 遍历函数体 AST，收集所有 awy 挂起点，编号 1..M
    - 构造 `%coro_state.N` 结构体：state(i32) + 所有局部变量 + 参数 + out 参数
    - 生成 `@coro_resume.N(%coro_state.N*)` 函数：
      - 入口 `switch %state` 跳转到各段
      - s0：原函数开头到第一个 awy
      - s1..sM：各 awy 之后到下一个 awy 或函数结束
      - 函数结束：设 state=-1，call `@nolang_async_done`，ret void
  - [ ] awy 挂起点代码生成：
    - 检查 task.done
    - done=0：设 state=N，call `@nolang_async_wait(task)`，ret void
    - done=1：跳过，继续执行
  - [ ] 局部变量提升：原函数所有 alloca 改为 GEP 访问结构体字段
  - [ ] 非 async 函数中的 awy 报错（必须在 async 函数内）

- [ ] Task 5: 重写 generateRunExpression（run 创建状态机实例）
  - [ ] `src/build/llvm/expr.go`：删除 pthread_create 调用
  - [ ] 改为：alloca `%coro_state.N`，初始化 state=0，存参数
  - [ ] 构造 `%task = { coro_state_ptr, result_ptr, done=0 }`
  - [ ] call `@nolang_async_enqueue(%task)`
  - [ ] 返回 %task
  - [ ] `launchThreadFromFuture` 同步改造

- [ ] Task 6: 重写 generateAwaitExpression（awy yield/resume）
  - [ ] `src/build/llvm/expr.go`：删除 pthread_join 调用
  - [ ] awaitTaskVar：检查 task.done，未完成则 yield（设 state + wait + ret）
  - [ ] awaitFutureCall/awaitFutureVar：同步调用 wrapper，保留
  - [ ] awy 结果若为堆类型，调用 trackLocalHeapVar

- [ ] Task 7: 模块级 awy 自动包装
  - [ ] `src/build/llvm/stmt.go`：检测模块级代码含 awy
  - [ ] 将模块级代码包装为匿名 async 函数 `%coro_state.__main`
  - [ ] main 入口：创建 main 协程实例，call `@nolang_async_run(%main_task)`
  - [ ] 无 awy 时保持原有同步执行路径

- [ ] Task 8: 创建 std/async 事件循环 Nolang 接口模块
  - [ ] `src/std/async/event-loop.no`：async-run/async-enqueue/async-wait 的 Nolang 封装
  - [ ] `src/std/async/time.no`：time-sleep-async(ms) 注册定时器后 yield
  - [ ] `src/std/async/net.no`：net-read-async/net-write-async 注册 IO 监听后 yield
  - [ ] `src/std/async/task.no`：task-yield/task-spawn 任务调度 API

- [ ] Task 9: IO 多路复用 FFI 封装
  - [ ] `src/std/async/poll.no`：POSIX poll/ppoll FFI
  - [ ] `src/std/async/epoll.no`：Linux epoll_wait（`#{linux-amd64}`/`#{linux-arm64}`）
  - [ ] `src/std/async/select.no`：Windows WSAPoll（`#{win-amd64}`/`#{win-arm64}`）

- [ ] Task 10: 测试更新
  - [ ] 删除 `tests/mem-safety/async-shared-race.no`（单线程无竞态）
  - [ ] 更新 `tests/mem-safety/async-alloca-escape.no`：无栈协程无栈逃逸，更新预期
  - [ ] 保留 `tests/mem-safety/async-str-result.no`：验证 awy 结果堆数据追踪
  - [ ] 保留 `tests/mem-safety/async-str-stress.no`：验证循环 run+awy 无泄漏
  - [ ] 更新 `tests/async.no`：验证场景在无栈协程下通过
  - [ ] 新增 `tests/test-async-event-loop.no`：事件循环 + 定时器 + IO

- [ ] Task 11: 验证
  - [ ] `make no` && `make lsp` 构建成功
  - [ ] `./bin/no vet src/std` 无新错误
  - [ ] 遍历 `tests/mem-safety/*.no` 全部无回归

# Task Dependencies
- Task 2 依赖 Task 1
- Task 3 依赖 Task 1
- Task 4 依赖 Task 2 和 Task 3（状态机变换需要新类型和运行时）
- Task 5 依赖 Task 4（run 依赖状态机结构）
- Task 6 依赖 Task 4 和 Task 5（awy 依赖状态机 yield）
- Task 7 依赖 Task 6（模块级包装依赖 awy 机制）
- Task 8 依赖 Task 3（Nolang 接口封装 C 运行时）
- Task 9 依赖 Task 8
- Task 10 依赖 Task 7 和 Task 8
- Task 11 依赖全部
