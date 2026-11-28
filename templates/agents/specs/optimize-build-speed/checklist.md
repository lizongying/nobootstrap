# Checklist

- [x] `make no` 在源码未变时跳过 `go build` 调用
- [x] `make no` 在源码变更后正常触发重新编译
- [x] `bin/no` 目录创建逻辑（`$(BINDIR)`）仍正常工作
- [x] `make no` 生成的二进制功能正常
