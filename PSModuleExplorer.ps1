<#
.SYNOPSIS
    Launches a WPF graphical explorer for browsing installed PowerShell modules,
    their exported commands, and full cmdlet help documentation.

.DESCRIPTION
    PSModuleExplorer.ps1 opens a Windows Presentation Foundation (WPF) desktop window
    that lets you interactively inspect all PowerShell modules available on the system:
      - Select any installed module from the top drop-down list (populated via
        Get-Module -ListAvailable).
      - Browse the commands/cmdlets exported by that module in the left pane
        (populated via Get-Command -Module).
      - Read the complete documentation (Get-Help -Full) for the selected command
        in the right pane, displayed in a scrollable monospaced view with a draggable
        splitter between panes.

.EXAMPLE
    .\PSModuleExplorer.ps1
    Opens the PowerShell Module Explorer WPF window.

.EXAMPLE
    powershell.exe -STA -File .\PSModuleExplorer.ps1
    Launches the PowerShell Module Explorer explicitly in a Single-Threaded Apartment
    (STA) host, which is required by WPF.

.NOTES
    File Name : PSModuleExplorer.ps1
    Version   : 1.0
    Author    : Neil Clinch
    Requires  : Windows with .NET PresentationFramework (WPF).
                Compatible with Windows PowerShell 5.1 and PowerShell 7+ on Windows
                (must run in an STA thread, which is the default in interactive hosts).

.LINK
    https://github.com/nclinch/PSModuleExplorer

.LINK
    https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/get-help
#>

# Load the WPF PresentationFramework assembly required for XAML UI rendering.
$null = Add-Type -AssemblyName PresentationFramework

# Define the WPF window layout in XAML:
#   Row 0: Labeled ComboBox listing all installed PowerShell modules.
#   Row 1: Labeled two-column split view with the command ListBox (1/4 width),
#          a draggable GridSplitter (center), and the read-only Consolas help
#          TextBox (3/4 width).
[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="PowerShell Module Explorer" Height="400" Width="600">
    <Grid>
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
        </Grid.RowDefinitions>
        <Grid Grid.Row="0" Margin="10,10,10,0">
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="*"/>
            </Grid.ColumnDefinitions>
            <TextBlock Grid.Column="0" Text="Module:" FontWeight="Bold" VerticalAlignment="Center" Margin="0,0,8,0"/>
            <ComboBox x:Name="ModuleComboBox" Grid.Column="1"/>
        </Grid>
        <Grid Grid.Row="1" Margin="10">
            <Grid.RowDefinitions>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="*"/>
            </Grid.RowDefinitions>
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="1*"/>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="3*"/>
            </Grid.ColumnDefinitions>
            <TextBlock Grid.Row="0" Grid.Column="0" Text="Commands" FontWeight="Bold" Margin="5,0,5,4"/>
            <TextBlock Grid.Row="0" Grid.Column="2" Text="Help Documentation" FontWeight="Bold" Margin="5,0,5,4"/>
            <ListBox x:Name="CmdletListBox" Grid.Row="1" Grid.Column="0" Margin="5"/>
            <GridSplitter Grid.Row="0" Grid.RowSpan="2" Grid.Column="1" Width="5" HorizontalAlignment="Stretch" VerticalAlignment="Stretch" Background="Gray"/>
            <TextBox x:Name="HelpTextBox" Grid.Row="1" Grid.Column="2" Margin="5" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" IsReadOnly="True" FontFamily="Consolas"/>
        </Grid>
    </Grid>
</Window>
"@

# Parse the XAML markup and instantiate the WPF Window object.
$reader = (New-Object System.Xml.XmlNodeReader $xaml)
$window = [Windows.Markup.XamlReader]::Load($reader)

# Retrieve named WPF controls from the loaded visual tree.
$moduleComboBox = $window.FindName("ModuleComboBox")
$cmdletListBox = $window.FindName("CmdletListBox")
$helpTextBox = $window.FindName("HelpTextBox")

# Validate that all expected UI controls were resolved before wiring data and events.
if (-not $moduleComboBox) { Write-Error "ModuleComboBox not found" }
if (-not $cmdletListBox) { Write-Error "CmdletListBox not found" }
if (-not $helpTextBox) { Write-Error "HelpTextBox not found" }

# Populate the module drop-down with every PowerShell module available on the machine.
$modules = Get-Module -ListAvailable
foreach ($module in $modules) {
    $null = $moduleComboBox.Items.Add($module.Name)
}

# Event handler: when the user picks a module, clear and repopulate the command list
# with all commands exported by that module.
$OnModuleSelectionChanged = {
    $null = $cmdletListBox.Items.Clear()
    $selectedModule = $moduleComboBox.SelectedItem
    if ($selectedModule) {
        $cmdlets = Get-Command -Module $selectedModule
        foreach ($cmdlet in $cmdlets) {
            $null = $cmdletListBox.Items.Add($cmdlet.Name)
        }
    }
}

# Event handler: when the user selects a command, fetch its full PowerShell help
# documentation and display it in the right-hand viewer pane.
$OnCmdletSelectionChanged = {
    $selectedCmdlet = $cmdletListBox.SelectedItem
    if ($selectedCmdlet) {
        $helpText = Get-Help $selectedCmdlet -Full | Out-String
        $helpTextBox.Text = $helpText
    }
}

# Bind selection-changed callbacks to the ComboBox and ListBox controls.
$null = $moduleComboBox.add_SelectionChanged($OnModuleSelectionChanged)
$null = $cmdletListBox.add_SelectionChanged($OnCmdletSelectionChanged)

# Display the WPF window modally until closed by the user.
try {
    $null = $window.ShowDialog()
} catch {
    Write-Error "An error occurred: $_"
}
