---
name: disk-content-cleanup
description: 磁盘内容分析清理 skill。当用户说“清理内存/磁盘”“看 C 盘/G 盘/D 盘大文件”“哪些文件可以删/移动”“帮我释放空间”“分析 Downloads/Temp/项目归档/作品集/视频/模型缓存”等需求时使用。默认只读扫描，按文件类型、目录位置、大小、时间、重复情况和可重建性判断风险，输出清理/移动/保留建议；只有用户明确点名并确认后才执行删除或移动。
---

# 磁盘内容分析清理 Skill

## 定位

这是一个安全优先的磁盘空间分析工作流，不是自动删除器。

目标是帮用户回答三件事：

1. 空间被谁占了。
2. 哪些可以低风险清理，哪些适合移动归档。
3. 删除/移动前如何二次确认，避免误伤系统、项目源文件和长期资产。

用户口语说“清理内存”时，先按“清理磁盘空间”理解；如果用户明确问 RAM，再改为进程/内存分析。

## 强制安全原则

- 默认只读扫描，不删除、不移动、不改名。
- 删除或移动前必须列出完整路径、大小、理由、风险等级，并得到用户明确同意。
- 不碰系统关键目录：`Windows`、`Program Files`、`Program Files (x86)`、`ProgramData`、`System Volume Information`、`$Recycle.Bin` 内部结构、`pagefile.sys`、`hiberfil.sys`、驱动目录。
- 对设计源文件、论文/作品集最终稿、项目数据集、模型权重、`.git`、数据库文件默认不删；只建议移动或让用户确认。
- 对 C 盘优先使用 Windows 官方工具建议：Storage Sense、Cleanup recommendations、Disk Cleanup。手工删除只处理用户目录和明确缓存。
- 对非系统盘优先做内容归档建议：安装包、压缩包、重复导出、视频素材、旧项目、备份文件。
- 运行删除/移动命令时遵守当前环境的权限审批规则；不要绕过审批。

## 快速流程

### Step 1: 明确扫描范围

识别用户给出的盘符或目录，例如：

- `C:\`
- `G:\`
- `G:\WORK`
- `Downloads`
- `AppData\Local\Temp`

如果用户只说“电脑很满”，先扫 C 盘和用户目录；如果用户给了盘符，就只扫该盘。

### Step 2: 只读扫描 + 自动出可视化面板

**默认走 wrapper**，一次完成「扫描 → 生成 HTML dashboard → 浏览器自动打开」。脚本路径以本 skill 目录为基准，调用时用绝对路径：

```powershell
& "{SKILL_DIR}\scripts\scan_and_visualize.ps1" -Root "G:\" -MinFileGB 0.5 -Top 50
```

其中 `{SKILL_DIR}` 是本 skill 的绝对路径（如 `C:\Users\ROG\Desktop\YAN的AI辅助生产系统V2\.agents\skills\7-系统工具skills\disk-content-cleanup`）。

输出位置：`$env:TEMP\disk_dashboard\`
- `scan_<drive>_<timestamp>.json` — 原始扫描数据
- `dashboard_<drive>_<timestamp>.html` — 可视化面板（自动在默认浏览器打开）

Dashboard 顶部为「💡 自动分析」卡片（健康度 pill + 4 列摘要：空间集中 / 立刻可释放 / 需确认 / 久未访问），下方 6 个面板：
1. 磁盘总览条（容量 / 剩余 / 使用率，>90% 红、>75% 黄、其他绿）
2. 目录占用 treemap
3. 文件类型分布饼图（按扩展名聚合）
4. 时间分布柱状图（按年份，找出久未动的大目录）
5. 风险等级饼图（绿低 / 黄中 / 橙高 / 红禁止）
6. 大文件表（按风险染色）+ 重复候选分组

所有数据均由 JS 从同一份 JSON 计算，无服务端逻辑，HTML 可直接转发给他人查看。

如果只要数据不要弹浏览器：加 `-NoOpen`。

**只要原始 JSON 不要可视化**时，直接调底层脚本：

```powershell
& "{SKILL_DIR}\scripts\analyze_disk.ps1" -Root "G:\" -MinFileGB 0.5 -Top 50
```

**所有脚本都不可用时**，使用 PowerShell 原生命令降级：

```powershell
[System.IO.DriveInfo]::GetDrives() | Where-Object { $_.Name -eq 'G:\' }
Get-ChildItem -LiteralPath "G:\" -Force
Get-ChildItem -LiteralPath "G:\" -Recurse -Force -File -ErrorAction SilentlyContinue |
  Where-Object { $_.Length -gt 1GB } |
  Sort-Object Length -Descending |
  Select-Object -First 80 FullName,Length,LastWriteTime
```

用 `[System.IO.DriveInfo]` 优先于 `Get-Volume`，因为普通权限下 `Get-Volume` 可能被拒绝。

### Step 3: 分类和风险判定

凡需要对扩展名/目录类型做风险判定，必须先读 `references/classification-rules.md`，不要凭记忆。

从该文件拿到：

- 风险四等级定义（低 / 中 / 高 / 禁止）
- 各类型扩展名的判断规则与默认动作
- 禁止触碰清单

按读到的规则给每个目录/文件打标签，输出四档（可优先清理 / 建议移动归档 / 需确认 / 不要碰）。

### Step 4: 给出行动建议

每条建议包含：

- 路径
- 大小
- 判断依据
- 风险等级
- 建议动作：删除 / 移动归档 / 保留 / 需打开确认

先给用户“最少动作换最大空间”的方案。

### Step 5: 执行前确认

如果用户说“删这些”，再次确认具体文件列表。只处理用户点名或你列出后用户明确同意的路径。

重复文件默认保留更接近主归档/最终作品目录的一份，删除课程项目或临时导出目录中的副本。

## 输出模板

```text
盘/目录概况
- 总容量:
- 剩余:
- 最大目录:

最值得处理的空间
1. [路径] - [大小] - [原因] - [建议动作] - [风险]
2. ...

可优先清理
- 预计释放: xxGB

建议移动归档
- 预计迁移: xxGB

需确认
- 原因:

不要碰
- 原因:

建议顺序
1. 先处理低风险安装包/压缩包/重复导出。
2. 再处理视频、会议录制、旧作品集版本。
3. 最后整体归档旧项目目录。
```

## 执行动作话术

删除前：

```text
我将只删除你确认的这些文件：
- path1 (xGB)
- path2 (yGB)

不会处理其他文件。确认后我再执行。
```

移动前：

```text
我建议把这些移到 [目标目录]：
- path1 (xGB)
- path2 (yGB)

移动后原路径不再占用空间，但项目引用可能需要重新定位。
```

