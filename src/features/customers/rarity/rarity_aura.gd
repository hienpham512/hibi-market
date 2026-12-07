class_name RarityAura
extends Node3D
## The idle aura of a Mythic or Legendary customer (docs/rarity.md section 2, docs/vfx.md): a soft ring of light on
## the ground at its feet that slowly breathes, and a few motes drifting up from it. Gold for Legendary; vermilion with
## gold motes for Mythic. Slow and subtle; it hides with its character. Under 16 particles.

const RING_SIZE_M: float = 1.15
const BREATH_SECONDS: float = 3.2
const MOTES: int = 10
const GOLD: Color = Color(0.98, 0.84, 0.46)
const VERMILION: Color = Color(0.9, 0.36, 0.24)

var tier: RarityTier
var ring: MeshInstance3D
var motes: CPUParticles3D
var _time: float = 0.0
var _ring_alpha: float = 0.5


## The aura for a tier; null when the tier has none (idle_aura off).
static func make(for_tier: RarityTier) -> RarityAura:
	if for_tier == null or not for_tier.idle_aura:
		return null
	var aura := RarityAura.new()
	aura.tier = for_tier
	return aura


## Ring and mote colours: Legendary all gold (its tier colour), Mythic its vermilion ring with gold motes.
func colours() -> Array[Color]:
	var ring_colour: Color = tier.colour.lightened(0.12)
	var mote_colour: Color = tier.edge if tier.edge.a > 0.0 else GOLD
	if tier.tier == RarityTier.Tier.LEGENDARY:
		mote_colour = GOLD
	return [ring_colour, mote_colour]


func _ready() -> void:
	name = "RarityAura"
	var tint: Array[Color] = colours()
	var plane := PlaneMesh.new()
	plane.size = Vector2(RING_SIZE_M, RING_SIZE_M)
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.blend_mode = BaseMaterial3D.BLEND_MODE_ADD  # light on the ground, never a dark disc
	shade.albedo_texture = RarityTextures.ring()
	shade.albedo_color = Color(tint[0], _ring_alpha)
	shade.disable_receive_shadows = true
	plane.material = shade
	ring = MeshInstance3D.new()
	ring.name = "Ring"
	ring.mesh = plane
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position.y = 0.025
	add_child(ring)
	motes = CPUParticles3D.new()
	motes.name = "Motes"
	motes.amount = MOTES
	motes.lifetime = 3.6
	motes.preprocess = 3.6
	motes.local_coords = false
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	motes.emission_ring_axis = Vector3.UP
	motes.emission_ring_radius = RING_SIZE_M * 0.36
	motes.emission_ring_inner_radius = RING_SIZE_M * 0.28
	motes.emission_ring_height = 0.0
	motes.position.y = 0.05
	motes.direction = Vector3.UP
	motes.spread = 8.0
	motes.gravity = Vector3.ZERO
	motes.initial_velocity_min = 0.08
	motes.initial_velocity_max = 0.16
	motes.mesh = RarityArrival.particle_quad(0.06, RarityTextures.sparkle())
	motes.color = tint[1]
	motes.color_ramp = RarityArrival.fade_ramp(0.9)
	motes.scale_amount_curve = RarityArrival.grow_curve()
	add_child(motes)


func _process(delta: float) -> void:
	_time += delta
	var breath: float = 0.5 + 0.5 * sin(_time * TAU / BREATH_SECONDS)
	ring.scale = Vector3.ONE * lerpf(0.94, 1.04, breath)
	(ring.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color.a = lerpf(0.32, 0.6, breath)
