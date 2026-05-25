# 磁盘内容分类与清理规则

## 风险等级

| 等级 | 含义 | 默认动作 |
|---|---|---|
| 低 | 可重建、可重下、明显临时或重复 | 可建议删除 |
| 中 | 可能有用，但不应常驻当前盘 | 建议移动归档 |
| 高 | 项目源文件、个人资产、论文/作品集关键材料 | 需用户确认 |
| 禁止 | 系统关键文件或无法判断后果 | 不动 |

## 低风险候选

| 类型 | 例子 | 判断 | 建议 |
|---|---|---|---|
| 未完成下载 | `.crdownload`, `.part` | 浏览器没有正在下载 | 删除 |
| 安装包 | `.exe`, `.msi`, `.dmg`, `.pkg` | 软件已安装或版本过旧 | 删除或移走 |
| 旧临时文件 | `Temp`, `.tmp` | 非当天、非正在使用 | 删除 |
| 重复导出 | 同名/同大小 PDF、视频成片 | 保留最终版 | 删除副本 |
| 可重建开发缓存 | npm/pnpm/pip cache | 删除会重新下载 | 删除或按需清 |

## 中风险候选

| 类型 | 例子 | 判断 | 建议 |
|---|---|---|---|
| 压缩包备份 | `.zip`, `.rar`, `.7z` | 旁边已有解压目录或可重下 | 移动归档，确认后删除 |
| 视频素材 | `.mp4`, `.mov`, `.mkv` | 占用大，通常是资产 | 移到外盘 |
| 会议录制 | TencentMeeting, Zoom 等 | mp4 可播放时中间格式可清 | 保留成片，清中间文件 |
| 旧项目目录 | 课程/竞赛/客户 archive | 短期不用 | 整体归档 |

## 高风险候选

| 类型 | 例子 | 原因 |
|---|---|---|
| 设计源文件 | `.psd`, `.psb`, `.ai`, `.3dm`, `.blend` | 可能是唯一可编辑源 |
| 项目数据 | `.db`, `.dbf`, `.shp`, `.sqlite`, `.csv` | 可能影响复现实验 |
| AI 模型权重 | `.safetensors`, `.ckpt`, `.onnx`, `.engine` | 可重下但体积大、环境依赖强 |
| Git 仓库 | `.git` | 删除会破坏版本历史 |
| 论文/作品集最终稿 | final PDF, portfolio, thesis | 个人关键资产 |

## 禁止触碰

- `C:\Windows`
- `C:\Program Files`
- `C:\Program Files (x86)`
- `C:\ProgramData`，除非用户明确知道具体应用缓存
- `System Volume Information`
- `pagefile.sys`
- `hiberfil.sys`
- 驱动、系统恢复、引导相关文件

## 官方参考

- Microsoft Storage Sense: https://support.microsoft.com/en-us/windows/manage-drive-space-with-storage-sense-654f6ada-7bfc-45e5-966b-e24aded96ad5
- Microsoft Free up drive space: https://support.microsoft.com/en-us/windows/empty-the-recycle-bin-in-windows-10-d4c8f8ef-a12e-8250-b0cf-2311960a31f9
- Microsoft cleanmgr: https://learn.microsoft.com/windows-server/administration/windows-commands/cleanmgr
- Microsoft Sysinternals DU: https://learn.microsoft.com/sysinternals/downloads/du

