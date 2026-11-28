# 优化 make no 构建速度 Spec

## Why
当前 `make no` 使用 `FORCE` 依赖，导致即使源码未变也每次重新执行 `go build`。虽然 Go 构建缓存使实际编译很快，但移除 `FORCE` 后可在源码未变时完全跳过构建调用，进一步缩短迭代时间。

## What Changes
- 移除 `make no` 目标的 `FORCE` 依赖，改用 Go 源码文件作为构建依赖
- 保留 `make lsp` 和 `make package` 现有行为不变

## Impact
- Affected specs: 无
- Affected code: `Makefile`（仅 `$(NO_BIN)` 目标相关行）

## ADDED Requirements

### Requirement: make no 增量构建
系统 SHALL 在 Go 源码未发生变化时跳过 `bin/no` 的重新编译。

#### Scenario: 无变更跳过编译
- **WHEN** 用户连续执行两次 `make no` 且 `src/` 下源码未变
- **THEN** 第二次执行应几乎无耗时（仅检查文件时间戳）
- **AND** 不触发 `go build` 命令

#### Scenario: 有变更重新编译
- **WHEN** 用户修改任一 Go 源码文件后执行 `make no`
- **THEN** 触发 `go build` 重新编译

## MODIFIED Requirements
无

## REMOVED Requirements
无
