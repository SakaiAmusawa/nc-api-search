# NC Cloud API Search - Claude Code Skill

让 Claude Code 帮你快速搜索 NC Cloud (用友 NC Cloud) 框架中的 API，告别"不知道 NC 有没有这个方法"的困扰。

## 功能

- 自动检测 NC Home 路径
- 一次性构建 31万+ 类的索引（3288 个 JAR，8 分钟）
- 130ms 即时搜索
- 支持 javap 查看 public 方法签名
- 中英文关键词自动映射

## 安装

### 方式一：直接安装 .skill 文件

```bash
claude skills install nc-api-search.skill
```

### 方式二：手动安装

将 `nc-api-search/` 目录复制到 `~/.claude/skills/` 下。

### 方式三：从 GitHub 安装

```bash
git clone https://github.com/YOUR_USER/nc-api-search.git ~/.claude/skills/nc-api-search
```

## 使用

安装后，在 Claude Code 中自然对话即可触发：

```
"帮我找一个单据类型转化的方法"
"NC 有没有自动填充辅数量的类"
"find a method for bill flow conversion"
"搜索 NC Cloud 的价格计算器"
```

## 前置条件

- Windows 系统（PowerShell 5.1+）
- JDK 17（需要 `jar` 和 `javap` 命令）
- NC Cloud 2111 或更高版本

## 工作原理

```
用户提问 → 技能触发 → 检查类索引(不存在则构建)
    ↓
Select-String 搜索索引(130ms) → 展示匹配类名及 JAR 路径
    ↓
javap 反编译 public 方法签名 → 展示可用方法
```

## 文件结构

```
nc-api-search/
├── SKILL.md                          # 技能主指令
└── scripts/
    ├── build-class-index.ps1         # 索引构建脚本（一次性）
    └── nc-search.ps1                 # 搜索脚本
```

## 许可

MIT License
