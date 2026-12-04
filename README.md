# dotfile

在 macOS 或 Debian 上，从仓库目录运行同一个安装脚本。

```sh
bash copy.sh
```

macOS 支持 Zsh 和 Bash，Debian 支持 Bash。安装后打开一个新终端即可加载配置。macOS 使用自定义 `ZDOTDIR` 时，请在运行脚本前导出该变量。

需要覆盖的配置会先备份到同一目录下的 `*.dotfile-backup.*` 文件。重复安装只会写入一次 shell 启动配置。

GitHub SSH 的模板包含固定的密钥路径和 SOCKS 代理地址，安装前请按本机设置调整 `.ssh/config`。
