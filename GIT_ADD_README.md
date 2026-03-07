# Git Commit Message Style Guide / Git 提交信息规范指南

To keep the codebase clean and maintainable, all commit messages should follow the `[TAG] description` format.
为了保持代码库的整洁和可维护性，我们采用统一的 Git 提交信息格式，所有提交信息都应遵循 `[TAG] description` 的格式。

---

## Tag Types / 标签类型

### [FEAT] - New Feature / 新功能
For adding new features or capabilities.
用于添加新功能或特性。

**Examples / 示例:**
```
[FEAT] add user authentication system
[FEAT] implement dark mode toggle
```

### [FIX] - Bug Fix / 修复
For fixing bugs, errors or issues.
用于修复 bug、错误或问题。

**Examples / 示例:**
```
[FIX] resolve null pointer exception in login module
[FIX] correct memory leak in image processing
```

### [DOCS] - Documentation / 文档
For documentation updates, comments or README changes.
用于文档更新、注释或 README 修改。

**Examples / 示例:**
```
[DOCS] update API documentation for v2.0
[DOCS] add installation guide
```

### [STYLE] - Code Style / 代码风格
For code formatting, style adjustments without affecting functionality.
用于代码格式化、风格调整，不影响功能。

**Examples / 示例:**
```
[STYLE] format code according to PEP8 standards
[STYLE] fix indentation in config files
```

### [REFACTOR] - Refactoring / 重构
For code refactoring, without adding new features or fixing bugs.
用于代码重构，不添加新功能也不修复 bug。

**Examples / 示例:**
```
[REFACTOR] simplify authentication logic
[REFACTOR] extract common functions to utils module
```

### [TEST] - Testing / 测试
For adding or modifying test code.
用于添加或修改测试代码。

**Examples / 示例:**
```
[TEST] add unit tests for user model
[TEST] update integration tests for API endpoints
```

### [CHORE] - Maintenance / 维护
For build tools, configuration or auxiliary file changes.
用于构建工具、配置或辅助文件的修改。

**Examples / 示例:**
```
[CHORE] update dependencies to latest versions
[CHORE] configure CI/CD pipeline
```

### [PERF] - Performance / 性能优化
For performance improvements.
专门用于性能改进。

**Examples / 示例:**
```
[PERF] optimize database query performance
[PERF] reduce memory usage in image processing
```

### [BREAKING] - Breaking Changes / 破坏性更改
For major changes that are not backward compatible.
用于不向后兼容的重大更改。

**Examples / 示例:**
```
[BREAKING] remove deprecated API endpoints
[BREAKING] change function signature for better usability
```

---

## Commit Message Format / 提交信息格式

### Basic Format / 基本格式
```
[TAG] 简洁明了的描述 / Clear and concise description

可选的详细说明... / Optional detailed description...
```

### Detailed Description / 详细说明
- For complex changes, add multi-line detailed explanation
- 对于复杂的更改，可以添加多行详细说明
- Explain the reason and impact
- 解释更改的原因和影响
- If related issue exists, mention the issue number
- 如果有关联的 issue，可以提及 issue 编号

**Examples / 示例:**
```
[FIX] resolve memory leak in image processing

- Fixed memory leak in JPEG decoder
- Added proper cleanup in error paths
- Related to issue #123
```

---

## Best Practices / 最佳实践

### ✅ Good / 好的提交信息
```
[FIX] alientek_tf-a build system improvements

- Fix stm32wrapper4dbg tool paths in Makefile.sdk
- Add missing -d parameter in wrapper tool call
- Add .gitignore and build.sh for better development experience
```

```
[FEAT] add tool stm32wrapper4dbg

Add STM32 wrapper tool for debugging with CMake build system
and proper .gitignore configuration.
```

### ❌ Bad / 不好的提交信息
```
fix bug
update
changes
```

---

## Checklist / 提交前检查清单

- [ ] Tag is correct? / 标签是否正确？
- [ ] Description is clear and concise? / 描述是否清晰简洁？
- [ ] Contains necessary details? / 是否包含必要的详细信息？
- [ ] Spelling is correct? / 拼写是否正确？
- [ ] Follows project conventions? / 是否遵循了项目规范？

---

## Related Links / 相关链接

- [Conventional Commits](https://conventionalcommits.org/)
- [Git Best Practices](https://git-scm.com/book/en/v2/Distributed-Git-Contributing-to-a-Project)

---

*This specification is based on project requirements. Please discuss improvements if needed.*
*本规范基于项目需求制定，如有疑问请随时讨论改进。*
