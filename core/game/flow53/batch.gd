extends RefCounted
# Small camera-facing meshes share one draw per batch. A cutout texture
# uses the real depth buffer, and never needs transparent-quad sorting.
static func create(root:Node,label:String,count:int,pixels:Image=null)->MultiMesh:
	var holder:=MultiMeshInstance3D.new()
	holder.name=label
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	if pixels!=null:
		mat.albedo_texture=ImageTexture.create_from_image(pixels)
		mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold=.5
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	quad.material=mat
	var result:=MultiMesh.new()
	result.transform_format=MultiMesh.TRANSFORM_3D
	result.use_colors=true
	result.mesh=quad
	result.instance_count=count
	result.visible_instance_count=0
	holder.multimesh=result
	holder.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(holder)
	holder.top_level=true
	holder.global_transform=Transform3D.IDENTITY
	return result
