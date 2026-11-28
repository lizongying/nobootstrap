# 修復 2D 陣列常數 Codegen Bug Spec

## Why

`./bin/no build src/std/hash/blake2.no` 失敗，錯誤為 `use of undefined value '%BLAKE2B-SIGMA'`。
根本原因是 Nolang 編譯器無法正確處理 `[12][16]i64` 巢狀 2D 陣列常數的 codegen：
- Parser 將 `BLAKE2B-SIGMA [12][16]i64 = [...]` 誤拆成兩個陳述句
- Codegen 沒有將巢狀 ArrayType 映射到 LLVM `[12 x [16 x i64]]` 型別
- 全域變數未發出、IndexExpression GEP 使用錯誤的元素型別

此 bug 為 pre-existing，**不是** add-map-keyword 工作所引入。
同時揭露另一個 pre-existing bug：vec store 路徑的型別推導假設 `val` 永遠為 i64，
當 `val` 已是 i32 時（例如 `and i32` 結果）會產生型別不匹配錯誤。

## What Changes

- **Parser**：讓 `[N][M]T` 被識別為單一巢狀 ArrayType（已完成，工作區已存在修改）
  - `isArrayDecl` 偵測 `[N][M]T` 巢狀陣列型別
  - `parseLetStatement` 遞迴解析 `[N][M]T` 元素型別
  - `parseTypeExpression` 遞迴解析 `[N][M]T`
- **Codegen 型別映射**：新增 `arrayTypeToLLVM`、`extractArrayElemType` 工具函式（已完成）
- **Codegen varLLVMType**：對巢狀 ArrayType 返回原始 LLVM 陣列型別 `[12 x [16 x i64]]`（已完成）
- **Codegen varLLVMType**：新增 IndexExpression case 處理 `s = arr2d[i]` 返回 `[16 x i64]*`（已完成）
- **Codegen 全域變數發出**：新增 `strings.HasPrefix(llvmType, "[")` 分支（已完成）
- **Codegen IndexExpression**：處理 2D 陣列與 pointer-to-array 的 GEP（已完成）
- **Codegen vec store 型別推導**：修復 `expr.go` 第 2177-2187 行的型別強制路徑
  - 當 `val` 已是目標型別時跳過 trunc
  - 當 `val` 為其他整數寬度時先 zext 或 trunc 到正確寬度
  - 對齊 `arr.set` 路徑（第 2125-2142 行）已採用的策略

## Impact

- Affected specs:
  - `fix-string-cmp-byte-dispatch/checklist.md` 提及此 bug 為 pre-existing（將被消除）
  - `add-map-keyword/tasks.md` Task 16/18 提及 `map.no` build 受此 bug 阻擋
- Affected code:
  - `src/parser/parser.go`（已完成修改）
  - `src/build/llvm/types.go`（已完成修改）
  - `src/build/llvm/stmt.go`（已完成修改）
  - `src/build/llvm/generator.go`（已完成修改）
  - `src/build/llvm/expr.go`（部分完成，vec store 路徑仍待修復）
- 不修改：
  - `src/std/hash/blake2.no` 原始碼
  - `tests/map.no` 原始碼
  - `.trae/specs/` 下現有 spec 檔案

## ADDED Requirements

### Requirement: 2D 陣列常數 Codegen

編譯器 SHALL 正確處理 `[N][M]T` 巢狀陣列常數的完整 codegen 流程。

#### Scenario: Parser 識別巢狀陣列型別
- **WHEN** 原始碼包含 `BLAKE2B-SIGMA [12][16]i64 = [...]`
- **THEN** Parser 將 `[12][16]i64` 解析為單一巢狀 ArrayType（外層 Size=12，Elem 為內層 ArrayType Size=16 Elem=i64）
- **AND** LetStatement 的 Type 為單一 ArrayType，非 ExpressionStatement + LetStatement 拆分

#### Scenario: 全域變數發出
- **WHEN** 模組級變數宣告為 `[12][16]i64`
- **THEN** Codegen 發出 `@"BLAKE2B-SIGMA" = global [12 x [16 x i64]] zeroinitializer`
- **AND** 註冊至 `g.globalVars`

#### Scenario: IndexExpression GEP
- **WHEN** 程式碼存取 `BLAKE2B-SIGMA[round]`（round 為索引）
- **THEN** Codegen 產生 GEP 指令使用元素型別 `[16 x i64]`
- **AND** 返回指向該 row 的指標 `[16 x i64]*`（不 load 整個 row）

#### Scenario: 巢狀索引讀取
- **WHEN** 程式碼存取 `BLAKE2B-SIGMA[round][i]`（先取 row 再取元素）
- **THEN** 第一層 GEP 返回 `[16 x i64]*` 指標
- **AND** 第二層 GEP 從該指標 load 出 `i64` 元素

### Requirement: Vec Store 型別推導

vec store 路徑（`vec[i] = val`）SHALL 正確推導 `val` 的實際 LLVM 型別，
不應假設 `val` 永遠為 i64。

#### Scenario: val 為 i64
- **WHEN** `val` 為 i64 暫存器且目標元素型別為 i32
- **THEN** 產生 `trunc i64 %val to i32` 指令

#### Scenario: val 已為目標型別
- **WHEN** `val` 為 i32 暫存器（例如來自 `and i32` 運算）且目標元素型別為 i32
- **THEN** 跳過 trunc，直接使用 `val` 進行 store

#### Scenario: val 為其他整數寬度
- **WHEN** `val` 為 i8 或 i16 暫存器且目標元素型別為 i32
- **THEN** 先 zext 到 i64 再 trunc 到 i32，或直接 zext/trunc 到目標寬度

## MODIFIED Requirements

### Requirement: vec[i] = val 型別強制

原本 `expr.go` 第 2177-2187 行：
```go
storeVal := val
if llvmElemType != "i64" && strings.HasPrefix(val, "%") {
    g.tmpIdx++
    truncReg := fmt.Sprintf("%%vec.set.trunc.%d", g.tmpIdx)
    if sb != nil {
        sb.WriteString(fmt.Sprintf("%s%s = trunc i64 %s to %s\n",
            g.indent(), truncReg, val, llvmElemType))
    }
    storeVal = truncReg
}
```

修改為對齊 `arr.set` 路徑（第 2125-2142 行）的策略：
- 使用 `g.intExprLLVMType(expr.Value)` 取得 `val` 的實際型別
- 若 srcType 與 llvmElemType 相同則跳過
- 若 srcType 為 i64 則 trunc
- 若 llvmElemType 為 i64 則 zext
- 其他情況（兩者皆非 i64）則 trunc 到目標寬度
