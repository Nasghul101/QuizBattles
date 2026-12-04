# uid://cfid8ydxnxm8p
extends Node
## Utils
##
## General-purpose utility functions shared across scripts to prevent code duplication.

## Path to the color codes JSON file
const COLOR_CODES_PATH: String = "res://data/color_codes.json"

## Scene path definitions for navigation
const SCENES: Dictionary = {
    "main_lobby": "res://scenes/ui/main_lobby_screen.tscn",
    "register_login": "res://scenes/ui/account_ui/register_login_screen.tscn",
    "account_management": "res://scenes/ui/account_ui/account_management_screen.tscn",
    "account_registration": "res://scenes/ui/account_ui/account_registration_screen.tscn"
}

## Last page selected in the main lobby during this app session.
var last_lobby_page: int = 0

## Parsed color_codes.json, loaded on first use.
var _color_codes: Dictionary = {}

## Tokens that already logged a missing-token warning.
var _warned_tokens: Dictionary = {}

## Locales supported by localization/ui_translations.csv, in priority order.
const SUPPORTED_LOCALES: PackedStringArray = ["en", "de", "zh_TW"]

## Default locale used when no stored preference or supported OS locale is found.
const DEFAULT_LOCALE: String = "en"


func _ready() -> void:
    _bootstrap_locale()


## Resolve and apply the active locale on startup.
##
## Priority: stored player preference -> supported OS locale -> DEFAULT_LOCALE.
func _bootstrap_locale() -> void:
    TranslationServer.set_locale(resolve_locale())


## Resolve the locale to use without applying it.
##
## Priority: stored player preference -> supported OS locale -> DEFAULT_LOCALE.
## @return: A locale code from SUPPORTED_LOCALES
func resolve_locale() -> String:
    var stored_locale: String = LocalCache.get_setting("locale", "")
    if not stored_locale.is_empty() and SUPPORTED_LOCALES.has(stored_locale):
        return stored_locale

    var os_locale: String = _map_os_locale(OS.get_locale())
    if SUPPORTED_LOCALES.has(os_locale):
        return os_locale

    return DEFAULT_LOCALE


## Map an OS locale string (e.g. "de_DE", "zh_Hant_TW") to a supported locale code.
##
## Chinese locales with Traditional script or TW/HK/MO region map to "zh_TW".
## @param os_locale: Raw locale string from OS.get_locale()
## @return: Mapped locale code, which may be unsupported
func _map_os_locale(os_locale: String) -> String:
    var normalized: String = os_locale.replace("-", "_")
    var parts: PackedStringArray = normalized.split("_")
    var language: String = parts[0].to_lower()
    if language == "zh":
        for part in parts:
            if part in ["Hant", "TW", "HK", "MO"]:
                return "zh_TW"
        return "zh"
    return language


## Clear the stored locale preference and re-apply the system-based locale.
func reset_app_locale() -> void:
    LocalCache.set_setting("locale", "")
    TranslationServer.set_locale(resolve_locale())


## Change the active app locale at runtime and persist the choice.
##
## @param locale: A locale code from SUPPORTED_LOCALES (e.g. "en", "de")
func set_app_locale(locale: String) -> void:
    if not SUPPORTED_LOCALES.has(locale):
        push_error("Utils: Unsupported locale '%s'" % locale)
        return

    TranslationServer.set_locale(locale)
    LocalCache.set_setting("locale", locale)


## Navigate to a scene by key with optional fallback
##
## @param scene_key: Key from SCENES dictionary
## @param fallback_key: Optional fallback scene key if primary fails
func navigate_to_scene(scene_key: String, fallback_key: String = "") -> void:
    var scene_path: String = SCENES.get(scene_key, "")

    if scene_path.is_empty():
        push_error("Utils: Unknown scene key '%s'" % scene_key)
        if not fallback_key.is_empty():
            navigate_to_scene(fallback_key)
        return

    if not ResourceLoader.exists(scene_path):
        push_error("Utils: Scene file does not exist at path: %s" % scene_path)
        if not fallback_key.is_empty():
            navigate_to_scene(fallback_key)
        return

    TransitionManager.change_scene(scene_path)


## Returns the full color codes dictionary parsed from color_codes.json.
##
## Values may be aliases. Use resolve_token() instead of parsing values directly.
func get_color_codes() -> Dictionary:
    if not _color_codes.is_empty():
        return _color_codes

    if not FileAccess.file_exists(COLOR_CODES_PATH):
        push_error("Utils: Color codes file not found at: %s" % COLOR_CODES_PATH)
        return {}

    var file: FileAccess = FileAccess.open(COLOR_CODES_PATH, FileAccess.READ)
    if file == null:
        push_error("Utils: Failed to open color codes file: %s" % str(FileAccess.get_open_error()))
        return {}

    var json_string: String = file.get_as_text()
    file.close()

    var json: JSON = JSON.new()
    var parse_result: Error = json.parse(json_string)
    if parse_result != OK:
        push_error("Utils: Failed to parse color codes JSON: %s" % json.get_error_message())
        return {}

    _color_codes = json.data
    return _color_codes


## Resolve a Color token from a section of color_codes.json
##
## Sections: "neon", "glow", "surfaces", "text", "states" (and the legacy
## "miscellaneous" / "category_colors"). Returns the fallback when the token is
## missing or null and logs a warning once per token.
func resolve_token(section: String, token_name: String, fallback: Color = Color.WHITE) -> Color:
    var key: String = "%s/%s" % [section, token_name]
    var current: String = key
    var visited: Dictionary = {}
    while not visited.has(current):
        visited[current] = true
        var parts: PackedStringArray = current.split("/", false, 1)
        if parts.size() != 2:
            break
        var section_data: Variant = get_color_codes().get(parts[0])
        if not section_data is Dictionary:
            break
        var value: Variant = section_data.get(parts[1])
        if not value is String:
            break
        if value.begins_with("@"):
            current = value.substr(1)
        elif Color.html_is_valid(value):
            return Color(value)
        else:
            break
    if not _warned_tokens.has(key):
        _warned_tokens[key] = true
        push_warning("Utils: Color token '%s' is missing, invalid, or has a cyclic alias" % key)
    return fallback

## Resolve a Color from the "miscellaneous" section of color_codes.json
##
## Returns the given fallback when the name is unknown or has no defined color.
func resolve_misc_color(color_name: String, fallback: Color = Color.WHITE) -> Color:
    return resolve_token("miscellaneous", color_name, fallback)


## Resolve the accent Color for a category name from color_codes.json
##
## Returns Color.WHITE when the category is unknown or has no defined color.
func resolve_category_color(category: String) -> Color:
    var codes: Dictionary = get_color_codes()
    var category_colors: Dictionary = codes.get("category_colors", {})
    if not category_colors.has(category):
        return Color.WHITE
    if category_colors[category] == null:
        return Color.WHITE
    return resolve_token("category_colors", category)


## Translate a canonical (English) category name for display in the current locale.
##
## The canonical name (e.g. "General Knowledge") is what question data and
## color_codes.json key off of, so callers must keep using it for lookups and
## only use the translated string for on-screen display.
##
## Falls back to the original category name if no matching CATEGORY_* key exists.
func translate_category(category_name: String) -> String:
    var key: String = "CATEGORY_" + category_name.to_upper().replace(" ", "_")
    var translated: String = tr(key)
    return category_name if translated == key else translated
