# MirrorLedger

部署完整性检查：知道哪些文件变了，而不只是知道哪个版本不对。

MirrorLedger 面向静态网站上线、备份恢复及镜像同步。它比较预期部署快照和实际快照，输出缺失、新增、变化和未变文件及其计数，供人阅读或 CI 消费。

注意：应该以目标站点转换完成后的预期文件建立基线，而非直接使用重写前的源站。工具只检查文件清单，不检查 HTTP 可用性、动态内容或网页视觉效果。

## 快速开始

准备 MoonBit 官方工具链和 Python 3.10+。MoonBit 原生工具包含目录扫描、流式 SHA-256、清单解析、验证、比较与报告。Python 可选脚本用于独立参考验证。

    moon run cmd/main --target native -- snapshot demo/expected > /tmp/expected.json
    moon run cmd/main --target native -- snapshot demo/actual > /tmp/actual.json
    moon run cmd/main --target native -- /tmp/expected.json /tmp/actual.json

示例结果：app.js 修改、index.html 不变、style.css 缺失、extra.txt 意外新增。完整实际报告见 demo/report.json，由官方在线编译器运行同等核心逻辑获得。

### 命令行的设计退出码

- 0：清单一致
- 1：文件有差异
- 2：读写失败、JSON 无效、数据无效或重复路径

### 清单格式

JSON 文件为对象数组，每项包含 path（相对路径，使用 /）、size（字节数，非负 32 位整数）、sha256（64 位小写十六进制摘要）。清单路径区分大小写；不允许符号链接、绝对路径、空路径、.、..、反斜杠或冒号。请避免向扫描目录本身重定向输出。仅扫描已静止的可信本地部署目录，不承诺抵御并发恶意修改。单文件限 2 GiB 以下。

重复条目由 compare 检测并阻止生成误导性差异。比较使用哈希映射，按清单顺序输出。Python 快照按照路径排序。

## 直接验证与精简报告

    moon run cmd/main --target native -- --details --diff-only verify /tmp/expected.json demo/actual

三个实用集成示例详见 [USAGE.md](USAGE.md)。

## 测试与构建

    moon check --target native
    moon test --target native
    moon build --target native
    python3 -m unittest discover -s tools -v

GitHub Actions 正在验证原生构建；请查看 Actions 获取最新测试结果。本地没有 MoonBit CLI；原生文件 I/O、项目构建及退出码通过 GitHub Actions 验证。较新的功能以最新工作流为准。核心比较、校验、JSON 序列化及真实摘要示例已在 MoonBit 官方在线编译器 JavaScript 后端运行成功；Python 快照 4 项本地测试全部通过，基础原生端到端测试和原生摘要比对已经在 GitHub Actions 成功运行。详见 TEST-RESULTS.md。

## 设计说明

- ledger.mbt：核心库，清单数据结构、检查、差异、计数、JSON。
- ledger_test.mbt：项目级测试，随 GitHub Actions 执行。
- cmd/main：原生 CLI 薄层，读取清单并输出报告。
- tools：辅助快照脚本和测试。
- demo：两份真实示例目录、SHA-256 清单与已观察到的报告。

参考 MoonBit 官方文档 https://docs.moonbitlang.com/en/latest/tutorial/cli-quickstart.html 。独立原创实现，无私人项目源代码。Apache-2.0 许可证。
