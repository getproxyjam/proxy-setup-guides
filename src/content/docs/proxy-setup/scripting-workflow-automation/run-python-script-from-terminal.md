---
title: "How to Run a Python Script in a Terminal"
description: "Run Python scripts from the command line on any major operating system, manage virtual environments, pass arguments, and fix common startup errors."
section: "scripting-workflow-automation"
slug: "proxy-setup/scripting-workflow-automation/run-python-script-from-terminal"
primary_keyword: "how to run python script"
search_intent: "informational"
last_reviewed: "2026-12-16"
sources:
  - "https://docs.python.org/3/using/windows.html"
  - "https://docs.python.org/3/library/venv.html"
  - "https://docs.python.org/3/using/cmdline.html"
  - "https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=run-python-script-from-terminal"
related:
  - "check-python-syntax-before-running"
  - "embedding-proxy-in-application-code"
  - "python-etl-pipeline-proxy"
---

Python scripts run from the terminal on Linux, macOS, and Windows with the same basic command, but the executable name, path handling, and environment setup differ enough to trip people up. This guide covers the common workflow from opening a terminal to passing arguments and environment variables, plus the errors that appear most often.

## Confirm that Python is installed

Open a terminal in the directory that contains your script. On Linux and macOS, check the interpreter:

```bash
python3 --version
```

macOS and many Linux distributions provide Python 3 as `python3`, while `python` may not exist or may point to an older version. On Windows, the official installer ships the Python Launcher, so this works from Command Prompt or PowerShell:

```powershell
py --version
```

If `python3` is missing on Linux, install it through the distribution package manager. On macOS, the system may prompt you to install command line developer tools, or you can install Python from python.org or a version manager. On Windows, download the installer from python.org and enable the option to add Python to `PATH` during setup.

## Run the script

With the terminal in the script directory:

```bash
python3 hello.py
```

On Windows:

```powershell
py hello.py
```

The script runs, prints output to the terminal, and exits. A zero exit status means success by convention; any other number is an error. You can inspect the last exit status in bash or zsh with `echo $?`, and in PowerShell with `$LASTEXITCODE`. Scripts can set their own status with `sys.exit(1)`.

If the script is elsewhere, pass its path:

```bash
python3 /home/ana/scripts/report.py
python3 "C:\Users\Ana\My Scripts\report.py"
```

Quote paths that contain spaces. In PowerShell, forward slashes work too, so `py "C:/Users/Ana/My Scripts/report.py"` is valid.

## Use a virtual environment for dependencies

Installing packages globally can break other tools. Create a project-local virtual environment with `venv`, which is part of the standard library:

```bash
python3 -m venv .venv
source .venv/bin/activate
python3 -m pip install requests
python3 hello.py
```

On Windows PowerShell:

```powershell
py -m venv .venv
.venv\Scripts\Activate.ps1
py -m pip install requests
py hello.py
```

After activation, the prompt usually shows the environment name, and `python3` or `py` resolves to the interpreter inside it. On Windows, if PowerShell blocks the activation script because of execution policy, run `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned` or use `.venv\Scripts\activate.bat` from Command Prompt. Deactivate with `deactivate`.

Running the script from the same environment matters. A frequent mistake is installing a package in one environment and executing the script with another interpreter, which produces `ModuleNotFoundError`. Check which interpreter is active with:

```bash
python3 -c "import sys; print(sys.executable)"
```

## Pass arguments and input

Command line arguments are available through `sys.argv`. For options and flags, use the `argparse` module from the standard library. For example, a script with `argparse` can be invoked as:

```bash
python3 report.py --date 2026-12-16 --output /tmp/report.csv
```

Input can also arrive through environment variables, which is common for proxy URLs and API tokens:

```bash
export APP_PROXY_URL="http://user:pass@host:8080"
python3 report.py
```

PowerShell uses `$env:APP_PROXY_URL = "http://user:pass@host:8080"`. Environment variables set this way last for the terminal session. Keep secrets out of shell history when possible by using a secrets manager or a local `.env` file loaded at runtime rather than typing them on the command line.

## Interact with the script while it runs

`input()` pauses and waits for text from the terminal. Piped data works as well:

```bash
printf "example.com\n" | python3 check.py
```

If the script reads from standard input and you want to test interactively, type the value and press Enter. To stop a running script, press Ctrl+C. That raises `KeyboardInterrupt`, which you can catch for cleanup. Ctrl+D on Linux and macOS or Ctrl+Z then Enter on Windows sends end-of-file on an interactive stream.

## Common errors and what they mean

- **`command not found: python3` or `python3` is not recognized.** Python is not installed or not on `PATH`. Install it and reopen the terminal, or call it by full path.
- **`can't open file ... No such file or directory`.** The working directory or filename is wrong. Run `pwd` (or `Get-Location` in PowerShell) and `ls` (or `dir`) to confirm where you are.
- **`ModuleNotFoundError`.** The package is missing from the active interpreter, or the script imports a local module that is not next to it. Activate the right environment and check the import path.
- **A permission error on activation or on a script file.** On Linux and macOS, make the file executable with `chmod +x script.py`, or simply run it through the interpreter. Avoid changing permissions on system directories.
- **Output shows a different IP than expected when using a proxy.** Ensure the environment variable is set in the same shell that launches Python, or pass the proxy explicitly in code. A proxy configured in another terminal tab or in an IDE does not affect this process.

Running a script from an IDE uses the editor's own interpreter setting, which may differ from your terminal virtual environment. When results diverge, compare the `sys.executable` path in both places.

## Make scripts convenient to rerun

On Linux and macOS, a shebang line such as `#!/usr/bin/env python3` lets you execute a script as `./script.py` after marking it executable. On Windows, file associations may launch a console and close it immediately, so running through `py` inside an existing terminal is more predictable. For shared work, add a short `README` with the exact interpreter version and install command. Consistent environments make a pipeline script behave the same on a laptop, a CI runner, and a server, including when outbound requests use [ProxyJam](https://proxyjam.com/isp-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=run-python-script-from-terminal) endpoints configured through environment variables.
