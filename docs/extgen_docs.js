/**
 * @function_partial gltf_get_version
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial gltf_last_error_code
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_last_error
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial gltf_load
 * @param {String} path
 * @param {Real} axes
 * @param {Real} flags
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __gltf_load_buffer
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} size
 * @param {String} name
 * @param {Real} axes
 * @param {Real} flags
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __gltf_load_async
 * @param {String} path
 * @param {Real} axes
 * @param {Real} flags
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_destroy
 * @param {Real} model
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_destroy_all
 * @function_end
 */

/**
 * @function_partial gltf_is_valid
 * @param {Real} model
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial gltf_model_count
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __gltf_file_add
 * @param {String} name
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} size
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_file_remove
 * @param {String} name
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_file_clear
 * @function_end
 */

/**
 * @function_partial gltf_file_count
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_model_info_json
 * @param {Real} model
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial gltf_get_format
 * @param {Real} model
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial gltf_get_bounds
 * @param {Real} model
 * @param {Real} index
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_scene_count
 * @param {Real} model
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_scene_default
 * @param {Real} model
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_warning_count
 * @param {Real} model
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_warning
 * @param {Real} model
 * @param {Real} index
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial gltf_mesh_count
 * @param {Real} model
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_mesh_name
 * @param {Real} model
 * @param {Real} mesh
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial gltf_primitive_count
 * @param {Real} model
 * @param {Real} mesh
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_primitive_vertex_count
 * @param {Real} model
 * @param {Real} mesh
 * @param {Real} prim
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_primitive_material
 * @param {Real} model
 * @param {Real} mesh
 * @param {Real} prim
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_primitive_has
 * @param {Real} model
 * @param {Real} mesh
 * @param {Real} prim
 * @param {Real} attribute
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial gltf_primitive_target_count
 * @param {Real} model
 * @param {Real} mesh
 * @param {Real} prim
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_vertex_count
 * @param {Real} model
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_vertex_stride
 * @param {Real} flags
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __gltf_primitive_write
 * @param {Real} model
 * @param {Real} mesh
 * @param {Real} prim
 * @param {Real} flags
 * @param {Real} pose
 * @param {Real} node
 * @param {Bool} bake
 * @param {Buffer} buffer
 * @param {Real} offset
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_node_count
 * @param {Real} model
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_node_name
 * @param {Real} model
 * @param {Real} node
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial gltf_node_find
 * @param {Real} model
 * @param {String} name
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_node_parent
 * @param {Real} model
 * @param {Real} node
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_node_child_count
 * @param {Real} model
 * @param {Real} node
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_node_child
 * @param {Real} model
 * @param {Real} node
 * @param {Real} index
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_node_mesh
 * @param {Real} model
 * @param {Real} node
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_node_skin
 * @param {Real} model
 * @param {Real} node
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_node_camera
 * @param {Real} model
 * @param {Real} node
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_node_light
 * @param {Real} model
 * @param {Real} node
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_node_world
 * @param {Real} model
 * @param {Real} node
 * @param {Real} element
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_material_count
 * @param {Real} model
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_material_name
 * @param {Real} model
 * @param {Real} material
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial gltf_texture_count
 * @param {Real} model
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_texture_image
 * @param {Real} model
 * @param {Real} texture
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_image_count
 * @param {Real} model
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_image_mime
 * @param {Real} model
 * @param {Real} image
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial gltf_image_path
 * @param {Real} model
 * @param {Real} image
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial gltf_image_size
 * @param {Real} model
 * @param {Real} image
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_image_save
 * @param {Real} model
 * @param {Real} image
 * @param {String} path
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __gltf_image_write
 * @param {Real} model
 * @param {Real} image
 * @param {Buffer} buffer
 * @param {Real} offset
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_skin_count
 * @param {Real} model
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_skin_joint_count
 * @param {Real} model
 * @param {Real} skin
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_skin_joint
 * @param {Real} model
 * @param {Real} skin
 * @param {Real} index
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_animation_count
 * @param {Real} model
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_animation_name
 * @param {Real} model
 * @param {Real} anim
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial gltf_animation_duration
 * @param {Real} model
 * @param {Real} anim
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_animation_find
 * @param {Real} model
 * @param {String} name
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_camera_count
 * @param {Real} model
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_light_count
 * @param {Real} model
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_pose_create
 * @param {Real} model
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_pose_destroy
 * @param {Real} pose
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_pose_reset
 * @param {Real} pose
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_pose_apply
 * @param {Real} pose
 * @param {Real} anim
 * @param {Real} time
 * @param {Real} weight
 * @param {Bool} loop
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_pose_blend
 * @param {Real} pose
 * @param {Real} anim_a
 * @param {Real} time_a
 * @param {Real} anim_b
 * @param {Real} time_b
 * @param {Real} blend
 * @param {Bool} loop
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_pose_set_translation
 * @param {Real} pose
 * @param {Real} node
 * @param {Real} x
 * @param {Real} y
 * @param {Real} z
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_pose_set_rotation
 * @param {Real} pose
 * @param {Real} node
 * @param {Real} x
 * @param {Real} y
 * @param {Real} z
 * @param {Real} w
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_pose_set_scale
 * @param {Real} pose
 * @param {Real} node
 * @param {Real} x
 * @param {Real} y
 * @param {Real} z
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_pose_set_weight
 * @param {Real} pose
 * @param {Real} node
 * @param {Real} index
 * @param {Real} value
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_pose_get_weight
 * @param {Real} pose
 * @param {Real} node
 * @param {Real} index
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_pose_node_world
 * @param {Real} pose
 * @param {Real} node
 * @param {Real} element
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial gltf_pose_model
 * @param {Real} pose
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __gltf_pose_set_rotations
 * @param {Real} pose
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} count
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __gltf_pose_write_skin
 * @param {Real} pose
 * @param {Real} skin
 * @param {Real} layout
 * @param {Buffer} buffer
 * @param {Real} offset
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __gltf_pose_write_nodes
 * @param {Real} pose
 * @param {Buffer} buffer
 * @param {Real} offset
 * @returns {Real}
 * @function_end
 */

/**
 * @struct_partial GltfLoadResult
 * @member {Real} request
 * @member {Real} model
 * @member {Real} error
 * @member {String} message
 * @member {String} path
 * @struct_end
 */

/**
 * @enum_partial GltfError
 * @member Ok
 * @member InvalidHandle
 * @member InvalidArgument
 * @member FileNotFound
 * @member InvalidFile
 * @member UnsupportedFormat
 * @member MissingData
 * @member OutOfRange
 * @member BufferTooSmall
 * @member OutOfMemory
 * @member TooManyOpen
 * @member NotReady
 * @member Busy
 * @member Internal
 * @enum_end
 */

/**
 * @enum_partial GltfAxes
 * @member Gltf
 * @member YUpLeftHanded
 * @member ZUpLeftHanded
 * @member ZUpRightHanded
 * @enum_end
 */

/**
 * @enum_partial GltfLoad
 * @member Default
 * @member GenerateTangents
 * @member FlipV
 * @member NoImages
 * @enum_end
 */

/**
 * @enum_partial GltfVertex
 * @member Position
 * @member Normal
 * @member Colour
 * @member Texcoord
 * @member Tangent
 * @member Texcoord2
 * @member Joints
 * @member Weights
 * @member Basic
 * @member Skinned
 * @member All
 * @enum_end
 */

/**
 * @enum_partial GltfMatrixLayout
 * @member Mat4
 * @member Mat3x4
 * @enum_end
 */

