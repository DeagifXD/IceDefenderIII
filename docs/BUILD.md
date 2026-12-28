# 冰城守卫者 III · 运行源码与打包

[返回首页](../README.md) · [游玩指南](PLAY.md)

## 运行源码

1. 在 Windows 上安装 [Godot 4.8 标准版](https://godotengine.org/download/archive/4.8-stable/)，下载或克隆本仓库。
2. 在 Godot 项目管理器中导入 [game/project.godot](../game/project.godot)，等待资源导入完成。
3. 按 **F5** 运行。仓库已包含贴图、配乐和音效，运行游戏无需安装 Python 或下载音色库。

自行生成发行包请看[测试与打包](#测试与打包)。

## 测试与打包

以下步骤用于生成 Windows x64 发行包。运行编辑器里的游戏无需导出模板。

1. 将 Godot 4.8 的 Windows x64 编辑器及同名的 `_console.exe` 一起解压到仓库根目录下的 `.tools/engine/`，保留官方文件名。也可以把名为 `godot` 的命令行程序加入 PATH。
2. 从与编辑器同版本的官方导出模板压缩包（`.tpz`）提取 `templates/windows_release_x86_64.exe`，保存为 `.tools/release.exe`，与[导出预设](../game/export_presets.cfg)保持一致。
3. 在仓库根目录用 PowerShell 7 执行以下命令。界面测试需要可用的图形桌面。

```powershell
.\tools\build.ps1
```

[构建脚本](../tools/build.ps1) 会导入资源、运行测试并导出程序，再检查打包后的[界面](../tests/release.gd)、[音频](../tests/audio.gd)和[无尽模式](../tests/endless.gd)。通过后会生成 `build/IceDefenderIII.exe` 和 `build/IceDefenderIII-Windows.zip`。ZIP 内含程序、[操作说明](../tools/windows-readme.txt)和 Godot 及第三方组件许可。

## 工程

- [游戏设计](GAME_DESIGN.md)、[术语表](../GLOSSARY.md)与[设计决策](adr)记录了三代的玩法和技术选择。
- 战斗数据见 [data.gd](../game/scripts/data.gd)，工坊与专精规则见 [workshop.gd](../game/scripts/workshop.gd)，战斗规则见 [battle.gd](../game/scripts/battle.gd) 与 [tactics.gd](../game/scripts/tactics.gd)，场景和模型分别在 [world.gd](../game/scripts/world.gd) 与 [forge.gd](../game/scripts/forge.gd)。
- [score.py](../tools/score.py) 生成基础音效并调用 [orchestra.py](../tools/orchestra.py) 渲染新配乐，[skill_sounds.py](../tools/skill_sounds.py) 生成技能和铸金音效，加上 `--tactics` 可生成出击、扑翼、寒息、电击与爆破音效，已生成的 OGG 可直接使用。修改模型后用 Godot 执行 `--path game --script ../tests/icons.gd` 重新渲染图鉴卡面。
- [chapters.py](../tools/chapters.py) 分章定义旋律、配器和战斗加奏。运行 `python tools/orchestra.py snow0 snow1 snow2 snow3 snow4` 可单独生成战役五章的十条音轨，运行 `python tools/score_preview.py` 从游戏资源生成两份 MP3 试听。
- 重新渲染配乐需要 NumPy、SoundFile 和 [VS Chamber Orchestra Community Edition](https://github.com/sgossner/VSCO-2-CE/tree/52ceb8232052f43e60090dbdccc6eff7d0252ac2) 的 master ZIP，保存在 `.tools/vsco.zip`。原始乐器单音由 Sam Gossner 与 Simon Dalzell 录制，Elan Hickler / Soundemote 剪辑，使用 CC0 1.0 授权。游戏仅打包渲染好的音乐。
- [自动战役](../tests/campaign.gd) 按顺序挑战 50 关，按前面关卡的实际收益升级塔与科技。[工坊测试](../tests/workshop.gd) 覆盖全塔升级、免费切换、重置返还、旧档迁移、续战和档案隔离。另有模拟、点击、读写、音频和压力测试。压测、截图使用预设场景，不写入玩家档案。
