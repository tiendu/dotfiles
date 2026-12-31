# sshe — SSH with familiar Bash and Vim settings

`sshe` is an optional interactive SSH wrapper, not a provisioning tool.
The normal `ssh` command is unchanged. Install the tracked `.local/bin/sshe`
into a directory on your local PATH, or check out these dotfiles as usual.

```sh
sshe dev
sshe -i ~/.ssh/ec2.pem ubuntu@server
sshe -p 2222 -J bastion ubuntu@private-server
sshe -o IdentitiesOnly=yes -i ~/.ssh/ec2.pem ubuntu@server
```

Use connection options before the destination; options with values take a
separate argument (e.g. `-p 2222`). `-i`, `-p`, `-J`, `-F`, `-o`, `-l`,
`-b`, `-c`, `-4`, `-6`, `-A`, `-a`, `-C`, `-v` and `-q` are accepted.
Use `-A` explicitly if you want agent forwarding (off by default). Only enable
it for trusted hosts. Use normal SSH for remote commands, port forwarding,
custom multiplexing, or other SSH options. SSH config host aliases and
connection settings are honored for both foreground connections.

Requires Bash and a modern OpenSSH SSH/SCP client (supporting
`ForkAfterAuthentication` and `SessionType`), a remote Unix login shell capable
of running POSIX shell commands, Bash, a writable remote home directory,
and SCP/SFTP support on the server. Vim, Neovim and optional CLI utilities
are used only if installed. Traditional vi uses its own defaults; Vim-tiny
may lack some Vim features. The SSH host must support a PTY for interactive use.

The script copies only `~/.bashrc` and `~/.vimrc` (or those in
`SSHE_CONFIG_ROOT`), appending session overrides. It starts Bash without the
remote login profile, retains the real remote HOME and working directory,
uses the remote account's `~/.bash_history` in append mode without history
filtering, keeps Vim state in the session directory, and keeps the SSH
private key local. Existing history-size settings still apply. Bash history
is not a substitute for system-level audit logging. Interactive `e`, `vim`, `nvim`, and Vim-compatible `vi`
use the transferred Vim configuration when available. External programs
invoking the native `$EDITOR` executable use remote editor defaults.
It does not start tmux, ship Zsh, install software, or
replace remote dotfiles. The normal remote tools and Git settings still apply.
Only transfer trusted config files; inspect them for secrets and side effects.
This is not a sandbox: commands and existing runtime plugins can still write
files on the server. The wrapper handles terminal capability fallback when
`infocmp` is available, but does not change the remote locale.

The procedure is sequential: SCP uploads a private, uniquely named directory
under the remote home; foreground SSH starts a remote Bash parent and its
interactive child; the parent removes the directory on exit. No SSH master,
control socket, background SSH or separate cleanup connection is created by
sshe. ProxyJump may still launch its normal transport subprocess. SCP and SSH
authenticate separately, so passwords or MFA may be requested twice.

If an upload is interrupted, login fails, or the host loses connectivity,
the session directory may remain. Its path is printed before upload. Inspect
and remove only that reported `~/sshe-session.*` directory after confirming
the session is no longer active. No automatic reconnect or retry is attempted.
Use only on systems where this workflow is authorized; a previous endpoint
security block should be reviewed by the administrator before reuse.
