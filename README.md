# daily-briefing

按[每日简报生成手册](briefing-playbook.md)汇总 Miniflux、Hacker News 和 Polymarket 的内容，生成中文 Markdown 简报，并通过 Yonder 发布到公会图书馆。

## 运行前准备

- 安装 Bash 和 `flock`，并配置一个可非交互运行的 harness：
  - **pi（默认）**：确保 `node` 和 `npx` 在 `PATH` 中。脚本通过 `npx` 启动 pi，使用 `axon` 的 `deepseek-v4.1-flash` 模型，需提前配置访问凭据。
  - **agy**：确保 `agy` 在 `PATH` 中，提前完成登录并配置执行任务所需的权限。
- 将 [pi-skills](https://github.com/Limour-dev/pi-skills) 中的 `miniflux`、`hn-briefing` 和 `polymarket` 安装到项目的 `.agents/skills/` 下，版本见 [skills-lock.json](skills-lock.json)。
- 设置 `MINIFLUX_URL` 和 `MINIFLUX_API_KEY`。可在 `~/.config/ai-env.sh` 中用 `export` 设置，脚本启动时会自动加载该文件。
- 将 Yonder 技能安装到 `~/.agents/skills/yonder/`，并在项目的 `.yonder/` 目录中配置公会成员身份和密钥 `member.key`。

## 运行简报

在项目根目录执行以下任一命令。除 `--help` 外，以下命令都会启动生成和发布流程。

```bash
./run-briefing.sh                 # 默认使用 pi
./run-briefing.sh --harness pi    # 显式选择 pi
./run-briefing.sh --harness agy   # 切换到 agy
./run-briefing.sh agy             # 简写，同 --harness=agy
./run-briefing.sh --help          # 查看用法
```

脚本以自身所在目录为工作目录。也可以从其他目录通过脚本的绝对路径运行，无需先 `cd` 到项目目录。

## 定时运行

用 `crontab -e` 添加以下任务，每天 06:00 使用 agy 运行。将示例路径替换为脚本的实际绝对路径，省略 `--harness agy` 即使用 pi。

```cron
0 6 * * * /path/to/daily-briefing/run-briefing.sh --harness agy
```

确保 cron 或 `~/.config/ai-env.sh` 设置的 `PATH` 包含所选 harness 需要的命令。cron 按其配置的时区调度，简报日期按 `Asia/Shanghai` 计算。

## 输出与重试

- 简报：`briefing-playbook/briefing-YYYY-MM-DD.md`
- 日志：`briefing-playbook/run-YYYY-MM-DD.log`，记录所选 harness、执行输出和退出码。发布成功后可在日志中查看 Yonder 文献编号。

两个 harness 共用 `briefing-playbook/briefing.lock`。上一次任务尚未结束时，新任务会跳过。若已有当天的 Markdown 定稿，手册要求保留原稿并核对入馆状态，不重复发布。

脚本启动前检查的是同名非空 `.html` 文件，而手册生成的是 `.md` 文件。因此，仅有 Markdown 定稿时，重跑仍会启动 harness 执行入馆核对。
