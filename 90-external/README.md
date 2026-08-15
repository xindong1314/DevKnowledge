# 外部资源

这里保存有明确来源、许可证和版本记录的第三方资料。外部仓库使用 Git 子模块管理，避免把上游内容混入个人笔记的维护历史。

## Awesome DESIGN.md

- 本地目录：[awesome-design-md](awesome-design-md/README.md)
- 上游仓库：https://github.com/VoltAgent/awesome-design-md
- 主要内容：不同品牌和产品风格的 `DESIGN.md` 设计系统参考。

### 使用方法

1. 在 `awesome-design-md/design-md/` 中选择需要的品牌目录。
2. 阅读对应的 `DESIGN.md` 和预览文件。
3. 将选中的 `DESIGN.md` 复制到具体项目根目录，或让编码代理在实现 UI 时按需读取它。
4. 品牌资料可能随上游变化；正式使用前检查来源、许可证和当前网站表现。

不要直接修改子模块内的文件。个人补充、比较和实践结论应另写成知识库笔记，以免后续更新上游时丢失。

### 更新

```powershell
git -C E:\DevKnowledge submodule update --remote --merge 90-external/awesome-design-md
git -C E:\DevKnowledge add .gitmodules 90-external/awesome-design-md
git -C E:\DevKnowledge commit -m "Update awesome-design-md"
```
