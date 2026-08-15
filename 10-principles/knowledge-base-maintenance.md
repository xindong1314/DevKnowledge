---
title: 个人开发知识库维护原则
tags: [knowledge-management, workflow]
status: verified
verified_at: 2026-08-15
---

# 目标

让知识可查、可验证、可复用，并能被人和编码代理安全地按需读取。

# 原则

- 一篇笔记解决一个清晰问题。
- 标题使用用户可能搜索的词，例如具体错误、框架特性或决策主题。
- 代码示例保持最小、完整，并注明语言或配置类型。
- 外部资料以链接和摘要为主，不复制无法持续维护的大段正文。
- 易变化内容必须记录 `applies_to`、`sources` 和 `verified_at`。
- 无法验证的内容保留为 `draft`，不要伪装成确定结论。
- 项目事实高于通用笔记；官方文档高于二手文章。

# 生命周期

```text
inbox -> draft -> verified -> stale -> archived
```

- `draft`：已经整理，但尚未实际验证。
- `verified`：通过官方资料、测试或项目实践验证。
- `stale`：适用版本已经明显落后，等待复查。
- `archived`：保留历史价值，但不应指导新实现。

