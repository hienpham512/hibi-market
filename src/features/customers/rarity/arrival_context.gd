class_name ArrivalContext
extends RefCounted
## What a rarity arrival may touch around its customer (RarityArrival): every field is optional, and an arrival simply
## skips the parts it has nothing for (no lighting: no lantern brightening; no camera: no camera hint...).

## A spirit (CustomerProfile.night): Mythic shows fox fire instead of petals.
var night: bool = false
## The customer's name (English; translated when shown), for the Legendary toast.
var display_name: String = ""
## The other customers about: those near a Mythic or Legendary arrival turn to look.
var crowd: Array[MarketCharacter] = []
## The day's light: its lanterns brighten for a Legendary arrival.
var lighting: DayLighting
## The market camera: a Legendary arrival's short camera hint.
var camera: MarketCamera
## Where the toast goes (null: the scene tree's current scene, else the root).
var ui_parent: Node
## Plays the camera hint (off for captures that frame their own shot).
var camera_hint: bool = true


## A context from a customer's profile (night, name) and the world around it.
static func for_profile(profile: CustomerProfile, crowd: Array[MarketCharacter] = [], lighting: DayLighting = null,
		camera: MarketCamera = null) -> ArrivalContext:
	var context := ArrivalContext.new()
	if profile != null:
		context.night = profile.night
		context.display_name = profile.character.display_name if profile.character != null else String(profile.id)
	context.crowd = crowd
	context.lighting = lighting
	context.camera = camera
	return context
