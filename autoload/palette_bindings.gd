# uid://c17o1m4wveqtx
extends Node
## Applies named palette tokens to authored UI colors before nodes become ready.
##
## Performance: resources (themes, StyleBoxes, materials, gradients) are shared
## between nodes and scene instances, so each one is colored only once per session.
## Re-coloring a shared Theme emits `changed` and makes every Control using it
## update, so doing it on every node_added made scene loads very slow.

## Node properties that may hold a bindable resource (besides theme style overrides).
const RESOURCE_PROPERTIES: Array[StringName] = [&"theme", &"material", &"texture"]

## Instance ids of resources already colored this session.
var _applied_resources: Dictionary = {}

## Class name -> its theme_override_styles/* property names, so get_property_list()
## runs once per class instead of once per node.
var _style_override_names: Dictionary = {}


func _enter_tree() -> void:
    get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
    _apply_bindings(node)
    if not (node is Control or node is Window):
        return
    for property_name: StringName in RESOURCE_PROPERTIES:
        var value: Variant = node.get(property_name)
        if value is Resource:
            _apply_resource(value)
    for property_name: StringName in _get_style_override_names(node):
        var value: Variant = node.get(property_name)
        if value is Resource:
            _apply_resource(value)


func _get_style_override_names(node: Node) -> Array[StringName]:
    var node_class: String = node.get_class()
    if _style_override_names.has(node_class):
        return _style_override_names[node_class]
    var names: Array[StringName] = []
    for property: Dictionary in node.get_property_list():
        var property_name: String = property.name
        if property_name.begins_with("theme_override_styles/"):
            names.append(StringName(property_name))
    _style_override_names[node_class] = names
    return names


func _apply_resource(resource: Resource) -> void:
    if not (resource is Theme or resource is StyleBox or resource is ShaderMaterial \
            or resource is Gradient or resource is GradientTexture1D \
            or resource is GradientTexture2D):
        return
    var id: int = resource.get_instance_id()
    if _applied_resources.has(id):
        return
    _applied_resources[id] = true
    _apply_bindings(resource)
    for property: Dictionary in resource.get_property_list():
        if property.type != TYPE_OBJECT or not (property.usage & PROPERTY_USAGE_STORAGE):
            continue
        var value: Variant = resource.get(property.name)
        if value is Resource:
            _apply_resource(value)


func _apply_bindings(object: Object) -> void:
    if not object.has_meta("_palette_bindings"):
        return
    var bindings: Dictionary = object.get_meta("_palette_bindings")
    for property: String in bindings:
        var binding: Array = bindings[property]
        if object is Gradient and property == "colors":
            var colors: PackedColorArray = object.colors
            if binding.size() != colors.size():
                push_error("PaletteBindings: gradient binding count does not match its color stops on %s" % object)
            for index: int in range(mini(binding.size(), colors.size())):
                colors[index] = _resolve(binding[index], colors[index])
            # Only assign on change: setting a resource property emits `changed`.
            if colors != object.colors:
                object.colors = colors
        else:
            var original: Variant = object.get(property)
            if not original is Color:
                push_error("PaletteBindings: '%s' is not a color on %s" % [property, object])
                continue
            var resolved: Color = _resolve(binding, original)
            if resolved != original:
                object.set(property, resolved)


func _resolve(binding: Array, fallback: Color) -> Color:
    if binding.size() != 3 or not binding[0] is String or not binding[1] is String \
            or not (binding[2] is float or binding[2] is int):
        push_error("PaletteBindings: invalid color binding %s" % [binding])
        return fallback
    var resolved: Color = Utils.resolve_token(binding[0], binding[1], fallback)
    resolved.a *= float(binding[2])
    return resolved
