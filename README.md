# disk-content-cleanup

让 Claude Code 安全地帮你看清磁盘里到底装了什么、什么能删、什么该归档，输出一个**可视化 dashboard**，再由你点头执行清理。

不是自动删除器。**默认只读**，所有删除/移动都要你明确确认。

---

## 它能做什么

一句话调用，例如：

> 帮我看看 G 盘
>
> 清理一下 D 盘
>
> 哪些大文件可以删

Claude 会：

1. 扫描你指定的盘/目录（默认 ≥0.5 GB 的大文件，Top 50）
2. 自动生成一个 HTML dashboard 并在浏览器里打开
3. 按风险等级给出文字版清理建议
4. 你点头后再执行删除/移动

---

## Dashboard 长什么样

顶部「💡 自动分析」卡片：

- 健康度 pill（>90% 使用率 = 急需清理 / >75% = 建议清理 / >50% = 正常 / 其他 = 充裕）
- 📍 空间集中：Top 目录及占比
- 🟢 立刻可释放：回收站 + 低风险文件 + 重复浪费总和
- 🟠 需你确认：高风险大文件数和总量
- 📅 久未访问：≥2 年没动的大文件

下方 6 个面板：

| 面板 | 内容 |
|---|---|
| 📁 目录占用 Treemap | Top 目录按大小铺排，点击下钻 |
| 📊 文件类型分布 | 按扩展名聚合的环形图 |
| 📅 时间分布 | 按年份的柱状图 |
| ⚠️ 风险等级 | 绿低 / 黄中 / 橙高 / 红禁止 的环形图 |
| 📋 大文件列表 | 全部大文件，按风险染色 |
| 🔁 重复候选 | 同尺寸文件分组，方便选删 |

---

## 风险四等级

| 等级 | 默认动作 | 例子 |
|---|---|---|
| 🟢 低 | 可建议删除 | `.crdownload` / 旧安装包 / `.tmp` / `.3dmbak`（同目录有 .3dm 时） |
| 🟡 中 | 建议移动归档 | `.zip` / `.mp4` / 课程视频 / 旧项目目录 |
| 🟠 高 | 必须用户确认 | `.psd` / `.psb` / `.ai` / `.3dm` / `.blend` / `.safetensors` / `.ckpt` / `.onnx` / 论文/作品集 PDF / `.git` |
| 🔴 禁止 | 永远不动 | `Windows\` / `Program Files\` / `$Recycle.Bin\` / `pagefile.sys` / `System Volume Information\` |

完整规则在 `references/classification-rules.md`。

---

## 安装

### 方法一：项目内 skill（推荐）

把整个 `磁盘清理skill/` 目录拷到你的项目 `.claude/skills/` 下，重命名为英文目录（如 `disk-content-cleanup`）：

```bash
cp -r 磁盘清理skill ~/your-project/.claude/skills/disk-content-cleanup
```

### 方法二：全局 skill

```bash
cp -r 磁盘清理skill ~/.claude/skills/disk-content-cleanup
```

### 方法三：直接克隆

```bash
git clone https://github.com/<your-username>/disk-content-cleanup.git ~/.claude/skills/disk-content-cleanup
```

下次启动 Claude Code 时 skill 自动被识别。

---

## 使用

不用记命令，直接说人话。Claude 会自己调 skill：

```
> 帮我看看 G 盘哪些大文件可以删
> 清理一下 D:\Downloads
> 扫一下 C 盘
> 我电脑很满，帮我看看
```

如果你想自己直接调脚本（不经 Claude）：

```powershell
# 一键扫描 + 出 dashboard + 浏览器打开
& "<skill-dir>\scripts\scan_and_visualize.ps1" -Root "G:\" -MinFileGB 0.5 -Top 50

# 只要原始 JSON 不要 dashboard
& "<skill-dir>\scripts\analyze_disk.ps1" -Root "G:\" -MinFileGB 0.5 -Top 50

# 出 dashboard 但不弹浏览器
& "<skill-dir>\scripts\scan_and_visualize.ps1" -Root "G:\" -NoOpen
```

---

## 输出位置

- `$env:TEMP\disk_dashboard\scan_<drive>_<时间戳>.json`
- `$env:TEMP\disk_dashboard\dashboard_<drive>_<时间戳>.html`

HTML 是单文件、自包含（除一个 ECharts CDN），直接转发给别人也能看。

---

## 安全原则

- 默认只读扫描，不删除、不移动、不改名
- 删除/移动前必须列出完整路径、大小、理由、风险等级
- 不碰系统关键目录（清单见 `references/classification-rules.md`）
- 对设计源文件、论文/作品集最终稿、模型权重、`.git` 默认不删，只建议移动或让用户确认
- 对 C 盘优先推荐 Windows 官方工具（Storage Sense / Disk Cleanup）

---

## 文件结构

```
disk-content-cleanup/
├── SKILL.md                        # skill 入口，Claude 读这个决定何时触发
├── README.md                       # 你正在读的文件
├── references/
│   └── classification-rules.md     # 风险分类完整规则
├── scripts/
│   ├── analyze_disk.ps1            # 底层扫描，输出 JSON
│   ├── generate_dashboard.ps1      # JSON → HTML，含风险打标
│   └── scan_and_visualize.ps1      # 一键 wrapper（默认入口）
└── assets/
    └── dashboard_template.html     # 可视化模板（ECharts）
```

---

## 环境要求

- Windows + PowerShell 5.1 或更高（Windows 10/11 自带）
- [Claude Code](https://claude.com/claude-code) CLI
- 浏览器（自动弹 dashboard 用）
- 在线（ECharts 走 jsdelivr CDN；离线环境会看到空白图表，但文字数据正常）

macOS / Linux 暂未适配（脚本是 PowerShell）。需要的话欢迎提 issue。

---

## 已知边界

- **扫描时间**：完整 G 盘（450 GB）大约 1-3 分钟，取决于文件数
- **重复检测**：当前只按字节大小匹配，**会有同尺寸误报**（如不同的安装包）。要绝对准确请打开文件确认
- **C 盘**：不推荐手工清理 C 盘，优先用 Windows Storage Sense / Disk Cleanup，本 skill 主要服务非系统盘和用户目录

---

## License

MIT — 想分享、改、商用都欢迎，做了好玩的变体也欢迎告诉我。

---

## 作者

[@YAN](https://x.com/zhanlin990410) — 个人 IP / AI 生产系统 / 建筑 + 计算设计

如果这个 skill 帮你省了空间，欢迎到 X 上吼我一声。
