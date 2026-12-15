# PSModuleExplorer

A lightweight Windows Presentation Foundation (WPF) PowerShell GUI for exploring installed PowerShell modules, browsing their exported commands, and reading full `Get-Help` documentation side by side.

## Features

- **Module Browser**: Automatically discovers all installed PowerShell modules on the system (`Get-Module -ListAvailable`) in a top drop-down selector.
- **Command List**: Lists every cmdlet, function, and alias exported by the chosen module (`Get-Command -Module`).
- **Full Help Viewer**: Displays complete documentation (`Get-Help -Full`) in a read-only, scrollable `Consolas` text pane.
- **Resizable Split View**: Labeled **Module**, **Commands** (1/4 width), and **Help Documentation** (3/4 width) panes with a draggable center `GridSplitter`.

## Prerequisites

- **Windows** with .NET `PresentationFramework` (WPF).
- **Windows PowerShell 5.1** or **PowerShell 7+** on Windows (running in an STA thread, which is the default for interactive PowerShell consoles).

## Usage

```powershell
# Launch the GUI
.\PSModuleExplorer.ps1

# Launch explicitly with STA mode (if invoked from a non-STA host)
powershell.exe -STA -File .\PSModuleExplorer.ps1

# View built-in PowerShell documentation
Get-Help .\PSModuleExplorer.ps1 -Full
```

## How It Works

1. Loads the `PresentationFramework` assembly and builds the WPF window directly from inline XAML via `[Windows.Markup.XamlReader]::Load()`.
2. Populates `ModuleComboBox` using `Get-Module -ListAvailable`.
3. Selecting a module triggers `Get-Command -Module <SelectedModule>` to populate `CmdletListBox`.
4. Selecting a command triggers `Get-Help <SelectedCommand> -Full | Out-String` and renders the formatted documentation in `HelpTextBox`.

## License

MIT — see [LICENSE](LICENSE).
