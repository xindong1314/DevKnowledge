# Development Knowledge Index

## 快速搜索

在 PowerShell 中执行：

```powershell
E:\DevKnowledge\scripts\search.ps1 "Transactional"
```

也可以直接使用 ripgrep：

```powershell
rg --line-number --glob "*.md" "关键词" E:\DevKnowledge
```

## 知识入口

- [临时收集](00-inbox/README.md)
- [知识维护原则](10-principles/knowledge-base-maintenance.md)
- [技术栈](20-stacks/README.md)
  - [Java](20-stacks/java/README.md)
  - [Spring Boot](20-stacks/spring-boot/README.md)
    - [后端开发规范](20-stacks/spring-boot/backend-conventions.md)
  - [Vue 与 Vite](20-stacks/vue/README.md)
  - [数据库与缓存](20-stacks/databases/README.md)
  - [DevOps](20-stacks/devops/README.md)
  - [AI 辅助开发](20-stacks/ai-assisted-development/README.md)
- [操作手册](30-playbooks/README.md)
- [架构与设计模式](40-patterns/README.md)
- [代码片段](50-snippets/README.md)
- [技术决策](60-decisions/README.md)
- [项目复盘](70-retrospectives/README.md)
- [资料来源](80-sources/README.md)
- [外部资源](90-external/README.md)
  - [Awesome DESIGN.md](90-external/awesome-design-md/README.md)
- [笔记模板](templates/knowledge-note.md)

## 检索策略

1. 错误信息、类名、配置键和命令：优先精确搜索。
2. 架构思想、相似问题和模糊记忆：可使用语义检索。
3. 找到笔记后读取其来源、适用版本和 `verified_at`。
4. 笔记与项目现实冲突时，以当前代码、测试和官方文档为准。
