param(
    [Parameter(Mandatory = $true)][string]$Godot,
    [Parameter(Mandatory = $true)][string]$FixturePath
)

$ErrorActionPreference = 'Stop'
if (Test-Path -LiteralPath $FixturePath) {
    throw "Fixture path already exists: $FixturePath"
}

$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$fixture = [System.IO.Path]::GetFullPath($FixturePath)
New-Item -ItemType Directory -Path $fixture | Out-Null
foreach ($directory in @('autoload', 'tools', 'localization', 'scenes\ui\account_ui', 'scenes\ui\lobby_pages', 'scenes\ui\components')) {
    New-Item -ItemType Directory -Path (Join-Path $fixture $directory) -Force | Out-Null
}

foreach ($file in @(
    'autoload\toast_feedback.gd',
    'localization\ui_translations.csv',
    'scenes\ui\account_ui\register_login_screen.gd',
    'scenes\ui\account_ui\account_registration_screen.gd',
    'scenes\ui\lobby_pages\challenge_page.gd',
    'scenes\ui\lobby_pages\socials_page.gd',
    'tools\toast_feedback_test.gd',
    'tools\toast_feedback_test.tscn',
    'tools\toast_action_test.gd',
    'tools\toast_action_test.tscn',
    'tools\toast_test_mock.gd'
)) {
    Copy-Item -LiteralPath (Join-Path $root $file) -Destination (Join-Path $fixture $file)
}

$utf8 = New-Object System.Text.UTF8Encoding $false
function Write-FixtureFile([string]$Name, [string]$Content) {
    [System.IO.File]::WriteAllText((Join-Path $fixture $Name), $Content, $utf8)
}

$project = @'
config_version=5

[application]
config/name="toast-feedback-test"

[autoload]
NetworkStatusMonitor="*res://mock_monitor.gd"
OfflineAnswerQueue="*res://mock_queue.gd"
UserDatabase="*res://tools/toast_test_mock.gd"
LocalCache="*res://tools/toast_test_mock.gd"
GoogleSignInService="*res://tools/toast_test_mock.gd"
ToastFeedback="*res://tools/toast_test_mock.gd"
Utils="*res://tools/toast_test_mock.gd"
GlobalSignalBus="*res://tools/toast_test_mock.gd"
LiveUpdateService="*res://tools/toast_test_mock.gd"
TransitionManager="*res://tools/toast_test_mock.gd"
'@
Write-FixtureFile 'project.godot' $project
Write-FixtureFile 'mock_monitor.gd' @'
extends Node
signal connection_state_changed(is_connected: bool)
var is_connected: bool = false
func is_toast_test_fixture() -> bool:
    return true
'@
Write-FixtureFile 'mock_queue.gd' @'
extends Node
signal sync_failed(match_id: String, error_message: String)
signal all_answers_synced()
'@
Write-FixtureFile 'mock_account_popup.gd' @'
extends Control
class_name AccountPopup
signal friend_removed()
func open_for_friend(_username: String) -> void:
    pass
'@
Write-FixtureFile 'mock_friend_display.gd' @'
extends Button
class_name FriendDisplayComponent
func set_player_name(_value: String) -> void:
    pass
func set_win_count(_value: int) -> void:
    pass
func set_loss_count(_value: int) -> void:
    pass
func set_first_category(_value: Color) -> void:
    pass
func set_second_category(_value: Color) -> void:
    pass
func set_third_category(_value: Color) -> void:
    pass
'@
$emptyScene = @'
[gd_scene format=3]
[node name="Mock" type="Control"]
'@
foreach ($name in @('friend_display_component', 'name_display_button', 'face_random_opponent_display_component')) {
    Write-FixtureFile "scenes\ui\components\$name.tscn" $emptyScene
}

& $Godot --headless --editor --path $fixture --quit
if ($LASTEXITCODE -ne 0) { throw 'Fixture import failed.' }

$translations = @'

[internationalization]
locale/translations=PackedStringArray("res://localization/ui_translations.en.translation", "res://localization/ui_translations.de.translation", "res://localization/ui_translations.zh_TW.translation")
'@
Write-FixtureFile 'project.godot' ($project + "`n" + $translations)
foreach ($test in @('toast_feedback_test', 'toast_action_test')) {
    & $Godot --headless --path $fixture "res://tools/$test.tscn"
    if ($LASTEXITCODE -ne 0) { throw "$test failed." }
}
Write-Output "Tests passed. Fixture retained at: $fixture"
