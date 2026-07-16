# zsh-dev-config

跨设备 zsh 函数一致性 bootstrap。Mac 为作者机，其余平台消费。

同步范围：`~/zsh/functions/` 下除 `14-ai.zsh`（由 [claude-dev-config](https://github.com/lixiang117423/claude-dev-config) 管理）和 `98-local.zsh`（机器专属）外的全部 `.zsh` 模块。

## 作者机（Mac）：改完函数后

```bash
./setup.sh export          # 快照 live 函数进仓库，98-local.zsh 生成脱敏模板
# 核对 shell/98-local.zsh.template 无真实 token/密码
git add -A && git commit && git push
```

## 新设备：首次上手

```bash
git clone git@github.com:lixiang117423/zsh-dev-config.git
cd zsh-dev-config && ./setup.sh apply
# 如有 shell/98-local.zsh.template，按提示编辑 ~/zsh/functions/98-local.zsh 填入本地路径
exec zsh
```

## 超算/HPC（离线）：从 Mac 推

```bash
./setup.sh push offline    # rsync 仓库 + ssh 远程 apply
```

## 子命令

| 命令 | 作用 |
|---|---|
| `apply` | 部署到当前机 `~/zsh/functions`（幂等，98-local.zsh 存在则跳过） |
| `export` | （作者机）从 live 快照进仓库 |
| `check` | 对比已部署 vs 仓库，报漂移（只读；98-local.zsh 仅查存在性） |
| `push <host>` | rsync 仓库 + ssh 远程 apply |
