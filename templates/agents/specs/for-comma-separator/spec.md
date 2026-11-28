# for 循環分隔符改為逗號 Spec

## Why
Nolang 語法規範統一規定「一行內不允許使用 `;` 分隔多個語句」，但目前 C-style `for` 循環（`for init; cond; update { }`）的語法定義仍使用 `;` 作為 init/cond/update 三段之間的分隔符。這與整體語法風格不一致，並且 `;` 容易與其他語句中的分號混淆。應改用 `,` 作為分隔符，使 `for` 語法也遵守 Nolang 的統一風格。

## What Changes
- 更新 [docs/docs/lang/syntax.md](file:///Users/lizongying/IdeaProjects/no/docs/docs/lang/syntax.md) 中 `for` 三段式的範例（已由用戶修改為逗號）
- 修改 [src/parser/parser.go](file:///Users/lizongying/IdeaProjects/no/src/parser/parser.go) 中 `parseForStatement` 的 C-style for 邏輯：接受 `,` 或 `;` 作為 init/cond/update 的分隔符（**BREAKING**：若僅支援 `,`，則現有使用 `;` 的 for 循環會報錯）
- 修改 [src/fmt/formatter.go](file:///Users/lizongying/IdeaProjects/no/src/fmt/formatter.go) 中 `formatForStatement` 對於 C-style for 循環的輸出格式，從 `;` 改為 `,`
- 將以下 `.no` 文件中的 for 循環從 `;` 改為 `,`：
  - [tests/test_all.no](file:///Users/lizongying/IdeaProjects/no/tests/test_all.no) L57
  - [tests/test_for3.no](file:///Users/lizongying/IdeaProjects/no/tests/test_for3.no) L2
  - [test/bench/fib.no](file:///Users/lizongying/IdeaProjects/no/test/bench/fib.no) L15
  - [test/bench/fib_noprint.no](file:///Users/lizongying/IdeaProjects/no/test/bench/fib_noprint.no) L17
- 確保 parser 對向後相容：仍可解析 `;`（不破壞現有測試），但 formatter 統一輸出 `,`

## Impact
- Affected specs: 無既有 spec 直接受影響
- Affected code:
  - `src/parser/parser.go` (parseForStatement 中的 C-style for 處理)
  - `src/fmt/formatter.go` (formatForStatement 中的 C-style for 輸出)
  - `docs/docs/lang/syntax.md` (L180-183 範例)
  - 4 個 `.no` 文件中的 for 循環

## ADDED Requirements
### Requirement: for 循環使用逗號作為分隔符
The system SHALL accept `,` as the separator in C-style for loops (`for init, cond, update { }`).

#### Scenario: 使用逗號的 for 循環解析成功
- **WHEN** 用戶編寫 `for i=0, i < 5, i++ { ... }`
- **THEN** parser 成功解析為 ForStatement，並正確設置 Init、Condition、Update 三個欄位

#### Scenario: 向後相容使用分號的 for 循環
- **WHEN** 用戶編寫 `for i=0; i < 5; i++ { ... }`
- **THEN** parser 仍能成功解析，輸出 warning 提示用戶改用 `,`

## MODIFIED Requirements
### Requirement: for 循環格式化輸出
The formatter SHALL output C-style for loops using `,` as the separator (not `;`).

#### Scenario: 格式化帶 init/cond/update 的 for 循環
- **WHEN** 對 for 循環執行 `no fmt`
- **THEN** 輸出格式為 `for init, cond, update { ... }`

## REMOVED Requirements
無

## Implementation Notes
- 採用向後相容策略：parser 同時接受 `,` 和 `;`，但 formatter 統一輸出 `,`
- 這樣可以逐步遷移現有使用 `;` 的代碼
- 對於 `;` 的使用，parser 應輸出 deprecation warning
