# 用 Nolang 實現取代 libc 依賴 Spec

## Why
Nolang 目前有部分 數學函數和字串轉換函數依賴 libc/libm（透過 CLibCall），但這些函數可以用 Nolang 自身語法實現，無需依賴外部 C 庫。從簡單的開始逐步替換，可減少外部依賴、提高跨平台一致性。

## What Changes
- 在 math.no 中用 Nolang 實現 `cbrt`、`hypot`、`fmod`，移除對應的 CLibCall builtin
- 在 str.no 中用 Nolang 實現整數轉字串（`i64.to-str`、`u64.to-str` 等），移除對應的 sprintf CLibCall builtin
- 移除 `str.to-i64` 的 atoi CLibCall builtin（str.no 已有 Nolang 實現）
- 移除 `str.to-u64` 的 strtoull CLibCall builtin（str.no 已有 Nolang 實現）

## Impact
- Affected specs: math.no, str.no, number.no
- Affected code:
  - src/builtin/math_f64.go — 移除 cbrt/hypot/fmod 的 CLibCall
  - src/builtin/strconv.go — 移除 atoi/strtoull/sprintf 相關 CLibCall
  - src/build/llvm/decl.go — 移除不再需要的 libc declare
  - src/build/llvm/types.go — 從 clibFuncNames 移除已不需要的函數名
  - src/std/math.no — 新增 cbrt/hypot/fmod 實現
  - src/std/str.no — 新增整數轉字串實現

## ADDED Requirements

### Requirement: 數學函數 Nolang 實現
系統 SHALL 在 math.no 中用 Nolang 語法實現以下函數，不再依賴 libm：
- `cbrt(x f64) f64` — 立方根，使用 `pow(abs(x), 1.0/3.0) * sign` 實現
- `hypot(x f64, y f64) f64` — 歐幾里得範數，使用 `sqrt(x*x + y*y)` 實現
- `fmod(x f64, y f64) f64` — 浮點取餘，使用 `x - trunc(x/y) * y` 實現

#### Scenario: cbrt 正確計算
- **WHEN** 調用 `cbrt(8.0)`
- **THEN** 返回 `2.0`

#### Scenario: cbrt 負數
- **WHEN** 調用 `cbrt(-8.0)`
- **THEN** 返回 `-2.0`

#### Scenario: hypot 正確計算
- **WHEN** 調用 `hypot(3.0, 4.0)`
- **THEN** 返回 `5.0`

#### Scenario: fmod 正確計算
- **WHEN** 調用 `fmod(10.5, 3.0)`
- **THEN** 返回 `1.5`

### Requirement: 整數轉字串 Nolang 實現
系統 SHALL 在 str.no 中用 Nolang 語法實現整數到字串的轉換，不再依賴 sprintf：
- `i64.to-str() str` — 有號整數轉字串
- `u64.to-str() str` — 無號整數轉字串
- `i8/i16/i32.to-str()` — 複用 i64.to-str 邏輯
- `u8/u16/u32.to-str()` — 複用 u64.to-str 邏輯

#### Scenario: 正整數轉字串
- **WHEN** 調用 `(42).to-str()`（i64）
- **THEN** 返回 `"42"`

#### Scenario: 負整數轉字串
- **WHEN** 調用 `(-42).to-str()`（i64）
- **THEN** 返回 `"-42"`

#### Scenario: 零轉字串
- **WHEN** 調用 `(0).to-str()`
- **THEN** 返回 `"0"`

## MODIFIED Requirements

### Requirement: str.to-i64 不再依賴 atoi
str.no 中已有 Nolang 實現的 `str.to-i64`，SHALL 移除 builtin 中的 atoi CLibCall，統一使用 Nolang 實現。

### Requirement: str.to-u64 不再依賴 strtoull
str.no 中已有 Nolang 實現的 `str.to-u64`，SHALL 移除 builtin 中的 strtoull CLibCall，統一使用 Nolang 實現。

## REMOVED Requirements

### Requirement: cbrt/hypot/fmod 的 CLibCall builtin
**Reason**: 改用 Nolang 實現，無需依賴 libm
**Migration**: 從 math_f64.go 移除對應 CLibCall，在 math.no 新增實現

### Requirement: 整數 to-str 的 sprintf CLibCall builtin
**Reason**: 改用 Nolang 實現，無需依賴 sprintf
**Migration**: 從 strconv.go 移除對應 CLibCall，在 str.no 新增實現

### Requirement: atoi/strtoull CLibCall builtin
**Reason**: str.no 已有 Nolang 實現，builtin 版本冗餘
**Migration**: 從 strconv.go 移除對應 CLibCall
