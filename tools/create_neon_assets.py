"""Blender 5.x asset build for Neon Velocity: Null Run.

Creates editable .blend sources, optimized GLBs, and original shared texture atlases.
Run with: blender --background --python tools/create_neon_assets.py
"""
from pathlib import Path
import math
import bpy
import numpy as np
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
PLAYER_SOURCE = ROOT / "assets/source/player/neon_runner.blend"
PLAYER_GLB = ROOT / "assets/models/player/neon_runner.glb"
KIT_SOURCE = ROOT / "assets/source/environment/neon_kit.blend"
KIT_GLB = ROOT / "assets/models/environment/neon_kit.glb"
TEX = ROOT / "assets/textures"
for path in (PLAYER_SOURCE.parent, PLAYER_GLB.parent, KIT_SOURCE.parent, KIT_GLB.parent, TEX):
    path.mkdir(parents=True, exist_ok=True)


def reset():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for block in (bpy.data.meshes, bpy.data.curves, bpy.data.armatures, bpy.data.materials, bpy.data.images, bpy.data.actions):
        pass


def atlas(path: Path, kind: str, size: int = 1024):
    yy, xx = np.mgrid[0:size, 0:size]
    uvx, uvy = xx / size, yy / size
    arr = np.zeros((size, size, 4), dtype=np.float32)
    arr[..., 3] = 1.0
    if kind == "player":
        arr[..., :3] = np.array([0.018, 0.028, 0.042])
        panels = ((xx // 128 + yy // 128) % 2) * 0.018
        arr[..., :3] += panels[..., None]
        seams = (np.mod(xx + yy * 2, 128) < 5) | (np.mod(xx * 2 - yy, 191) < 4)
        arr[seams, :3] = np.array([0.0, 0.92, 0.9])
        visor = (uvx > .55) & (uvy > .72)
        arr[visor, :3] = np.array([0.08, 0.55, 0.72])
    elif kind == "environment":
        arr[..., :3] = np.array([0.012, 0.018, 0.03])
        grid = (np.mod(xx, 128) < 5) | (np.mod(yy, 128) < 5)
        arr[grid, :3] = np.array([0.0, 0.48, 0.5])
        micro = (np.mod(xx + yy, 47) < 2)
        arr[micro, :3] += np.array([0.02, 0.05, 0.06])
    else:
        arr[..., :3] = np.array([0.025, 0.035, 0.052])
        chevron = np.mod(np.abs((xx % 256) - 128) + yy, 128) < 12
        arr[chevron, :3] = np.array([0.0, 0.75, 0.72])
        danger = (uvy > .5) & (np.mod(xx + yy, 96) < 16)
        arr[danger, :3] = np.array([0.9, 0.12, 0.28])
    img = bpy.data.images.new(path.stem, width=size, height=size, alpha=True)
    img.pixels.foreach_set(arr.ravel())
    img.filepath_raw = str(path)
    img.file_format = "PNG"
    img.save()
    return img


def material(name, color, emission=0.0, image=None, metallic=.55, rough=.28):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = rough
    if emission:
        bsdf.inputs["Emission Color"].default_value = (*color, 1)
        bsdf.inputs["Emission Strength"].default_value = emission
    if image:
        tex = m.node_tree.nodes.new("ShaderNodeTexImage")
        tex.image = image
        m.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return m


def bevel_cube(name, loc, scale, mat, bevel=.08, rotation=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(location=loc, rotation=rotation)
    ob = bpy.context.object
    ob.name = name
    ob.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    mod = ob.modifiers.new("Precision bevel", "BEVEL")
    mod.width = bevel
    mod.segments = 2
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.modifier_apply(modifier=mod.name)
    ob.data.materials.append(mat)
    return ob


def cylinder(name, loc, radius, depth, mat, vertices=10, rotation=(0, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=loc, rotation=rotation)
    ob = bpy.context.object
    ob.name = name
    ob.data.materials.append(mat)
    mod = ob.modifiers.new("Edge bevel", "BEVEL")
    mod.width = min(radius * .18, .05)
    mod.segments = 2
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.modifier_apply(modifier=mod.name)
    return ob


def join(objects, name):
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objects:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.join()
    objects[0].name = name
    return objects[0]


def build_player():
    reset()
    player_img = atlas(TEX / "neon_runner_atlas.png", "player")
    graphite = material("Runner_Graphite_Atlas", (.025, .045, .065), image=player_img)
    cyan = material("Runner_Cyan_Emission", (0.0, .95, .9), 5.0, metallic=.35, rough=.18)
    teal = material("Runner_Teal_Emission", (.02, .42, .5), 2.5, metallic=.4, rough=.2)
    visor = material("Runner_Visor", (.02, .32, .5), 4.0, metallic=.75, rough=.08)

    parts = []
    def part(ob, bone):
        group = ob.vertex_groups.new(name=bone)
        group.add(range(len(ob.data.vertices)), 1.0, "REPLACE")
        parts.append(ob)
        return ob

    part(bevel_cube("pelvis_shell", (0, 0, 1.02), (.29, .2, .2), graphite, .11), "pelvis")
    part(bevel_cube("torso_core", (0, 0, 1.55), (.39, .22, .43), graphite, .15), "chest")
    part(bevel_cube("chest_plate", (0, -.19, 1.66), (.3, .055, .25), teal, .055), "chest")
    part(bevel_cube("back_module", (.1, .24, 1.62), (.19, .08, .24), graphite, .06), "chest")
    part(bevel_cube("back_emitter", (.18, .32, 1.63), (.035, .04, .18), cyan, .025), "chest")
    part(cylinder("neck", (0, 0, 2.0), .115, .18, graphite, 10), "neck")
    part(bevel_cube("helmet", (0, 0, 2.22), (.255, .255, .28), graphite, .14), "head")
    part(bevel_cube("helmet_fin", (.12, .1, 2.43), (.065, .16, .1), teal, .04, rotation=(0, 0, -.22)), "head")
    part(bevel_cube("visor", (0, -.246, 2.25), (.2, .035, .065), visor, .035), "head")
    for side, sx in (("L", -1), ("R", 1)):
        part(bevel_cube(f"shoulder_{side}", (sx*.49, 0, 1.78), (.18 if side == "L" else .15, .22, .19), graphite, .1), f"upper_arm_{side}")
        part(cylinder(f"upper_arm_{side}", (sx*.59, 0, 1.48), .14, .55, graphite, 10, rotation=(0, .08*sx, 0)), f"upper_arm_{side}")
        part(cylinder(f"forearm_{side}", (sx*.62, -.015, 1.02), .13, .48, graphite, 10, rotation=(0, -.04*sx, 0)), f"lower_arm_{side}")
        part(bevel_cube(f"forearm_armor_{side}", (sx*.63, -.08, 1.12), (.15, .17, .22), teal if side == "L" else graphite, .08), f"lower_arm_{side}")
        part(bevel_cube(f"glove_{side}", (sx*.63, -.02, .72), (.13, .16, .13), graphite, .07), f"hand_{side}")
        part(cylinder(f"thigh_{side}", (sx*.2, 0, .58), .18, .72, graphite, 12, rotation=(0, -.025*sx, 0)), f"thigh_{side}")
        part(cylinder(f"shin_{side}", (sx*.21, 0, -.02), .145, .58, graphite, 10, rotation=(0, .025*sx, 0)), f"shin_{side}")
        part(bevel_cube(f"boot_{side}", (sx*.21, -.12, -.36), (.18, .31, .14), graphite, .09), f"foot_{side}")
        part(bevel_cube(f"leg_seam_{side}", (sx*.2, -.17, .55), (.025, .025, .27), cyan, .018), f"thigh_{side}")
    mesh = join(parts, "NeonRunner_Mesh")

    bpy.ops.object.armature_add(enter_editmode=True, location=(0, 0, 0))
    rig = bpy.context.object
    rig.name = "NeonRunner_Rig"
    arm = rig.data
    arm.name = "NeonRunner_Skeleton"
    arm.edit_bones.remove(arm.edit_bones[0])
    bones = {
        "root": ((0, 0, -.48), (0, 0, 0)),
        "pelvis": ((0, 0, .7), (0, 0, 1.16)),
        "spine": ((0, 0, 1.16), (0, 0, 1.48)),
        "chest": ((0, 0, 1.48), (0, 0, 1.9)),
        "neck": ((0, 0, 1.9), (0, 0, 2.06)),
        "head": ((0, 0, 2.06), (0, 0, 2.48)),
    }
    parents = {"pelvis":"root", "spine":"pelvis", "chest":"spine", "neck":"chest", "head":"neck"}
    for side, sx in (("L", -1), ("R", 1)):
        bones.update({
            f"upper_arm_{side}": ((sx*.36, 0, 1.82), (sx*.59, 0, 1.3)),
            f"lower_arm_{side}": ((sx*.59, 0, 1.3), (sx*.63, 0, .82)),
            f"hand_{side}": ((sx*.63, 0, .82), (sx*.63, -.04, .58)),
            f"thigh_{side}": ((sx*.2, 0, .82), (sx*.2, 0, .24)),
            f"shin_{side}": ((sx*.2, 0, .24), (sx*.21, 0, -.28)),
            f"foot_{side}": ((sx*.21, 0, -.28), (sx*.21, -.38, -.42)),
        })
        parents.update({f"upper_arm_{side}":"chest", f"lower_arm_{side}":f"upper_arm_{side}", f"hand_{side}":f"lower_arm_{side}", f"thigh_{side}":"pelvis", f"shin_{side}":f"thigh_{side}", f"foot_{side}":f"shin_{side}"})
    for name, (head, tail) in bones.items():
        b = arm.edit_bones.new(name)
        b.head, b.tail = head, tail
    for child, parent in parents.items():
        arm.edit_bones[child].parent = arm.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    mesh.parent = rig
    mod = mesh.modifiers.new("Armature", "ARMATURE")
    mod.object = rig

    def action(name, frames, poses):
        act = bpy.data.actions.new(name)
        rig.animation_data_create()
        rig.animation_data.action = act
        for pb in rig.pose.bones:
            pb.rotation_mode = "XYZ"
        for frame in frames:
            pose = poses(frame)
            for bone_name, rot in pose.items():
                pb = rig.pose.bones.get(bone_name)
                if pb:
                    pb.rotation_euler = rot
                    pb.keyframe_insert("rotation_euler", frame=frame, group=bone_name)
        if len(frames) > 1:
            act.frame_start, act.frame_end = min(frames), max(frames)
        return act

    def cyc_run(frame, fast=False):
        phase = math.sin((frame-1)/30*math.tau)
        amp = .92 if fast else .72
        return {"upper_arm_L":(phase*amp,0,0), "upper_arm_R":(-phase*amp,0,0),
                "lower_arm_L":(-.45+max(0,-phase)*.55,0,0), "lower_arm_R":(-.45+max(0,phase)*.55,0,0),
                "thigh_L":(-phase*amp,0,0), "thigh_R":(phase*amp,0,0),
                "shin_L":(max(0,phase)*1.05,0,0), "shin_R":(max(0,-phase)*1.05,0,0),
                "chest":(.12 if fast else .05,0,-phase*.06)}
    action("idle", [1, 30, 60], lambda f:{"chest":(math.sin(f/60*math.tau)*.025,0,0),"upper_arm_L":(0,0,-.08),"upper_arm_R":(0,0,.08)})
    action("ready", [1, 18, 36], lambda f:{"chest":(-.16,0,0),"thigh_L":(-.25,0,0),"thigh_R":(-.08,0,0),"upper_arm_L":(-.35,0,-.12),"upper_arm_R":(-.55,0,.12)})
    action("run", [1, 8, 16, 23, 31], lambda f:cyc_run(f))
    action("run_fast", [1, 8, 16, 23, 31], lambda f:cyc_run(f, True))
    action("lane_left", [1, 8, 16], lambda f:{"chest":(.08,0,-.28),"pelvis":(0,0,-.16),"upper_arm_L":(-.4,0,-.25)})
    action("lane_right", [1, 8, 16], lambda f:{"chest":(.08,0,.28),"pelvis":(0,0,.16),"upper_arm_R":(-.4,0,.25)})
    action("jump_anticipation", [1, 8], lambda f:{"pelvis":(-.16,0,0),"thigh_L":(-.4,0,0),"thigh_R":(-.4,0,0),"shin_L":(.65,0,0),"shin_R":(.65,0,0),"upper_arm_L":(-.6,0,0),"upper_arm_R":(-.6,0,0)})
    action("jump_rise", [1, 10], lambda f:{"thigh_L":(-.6,0,0),"shin_L":(.8,0,0),"thigh_R":(.2,0,0),"upper_arm_L":(-1.0,0,-.1),"upper_arm_R":(-.7,0,.1)})
    action("jump_apex", [1, 12], lambda f:{"thigh_L":(-.4,0,0),"shin_L":(.7,0,0),"thigh_R":(-.25,0,0),"shin_R":(.5,0,0),"upper_arm_L":(-.3,0,-.25),"upper_arm_R":(-.3,0,.25)})
    action("fall", [1, 12], lambda f:{"chest":(-.08,0,0),"upper_arm_L":(.35,0,-.35),"upper_arm_R":(.35,0,.35),"thigh_L":(.15,0,0),"thigh_R":(-.15,0,0)})
    action("land", [1, 7, 14], lambda f:{"pelvis":(-.22,0,0),"thigh_L":(-.4,0,0),"thigh_R":(-.4,0,0),"shin_L":(.55,0,0),"shin_R":(.55,0,0)})
    action("hard_land", [1, 10, 22], lambda f:{"chest":(-.42,0,0),"pelvis":(-.3,0,0),"thigh_L":(-.62,0,0),"thigh_R":(-.62,0,0),"shin_L":(1.0,0,0),"shin_R":(1.0,0,0),"upper_arm_L":(-.9,0,-.3),"upper_arm_R":(-.9,0,.3)})
    action("slide", [1, 10, 24], lambda f:{"chest":(-.82,0,0),"pelvis":(-.28,0,0),"thigh_L":(-1.0,0,0),"shin_L":(1.25,0,0),"thigh_R":(-.35,0,0),"shin_R":(.7,0,0),"upper_arm_L":(-.7,0,-.2),"upper_arm_R":(-.7,0,.2)})
    action("dodge_left", [1, 8, 16], lambda f:{"root":(0,0,-.24),"chest":(.12,0,-.35),"upper_arm_L":(-.55,0,-.5)})
    action("dodge_right", [1, 8, 16], lambda f:{"root":(0,0,.24),"chest":(.12,0,.35),"upper_arm_R":(-.55,0,.5)})
    action("stumble", [1, 8, 18], lambda f:{"chest":(-.4,.18,0),"upper_arm_L":(-1.1,0,-.6),"upper_arm_R":(-.2,0,.7),"thigh_L":(-.5,0,0)})
    action("impact", [1, 5, 14], lambda f:{"chest":(-.65,0,.18),"head":(-.35,0,0),"upper_arm_L":(.8,0,-.8),"upper_arm_R":(.8,0,.8)})
    action("death", [1, 14, 32, 48], lambda f:{"root":(-min(f/48,1)*1.25,0,.35),"chest":(-.8,0,.3),"head":(-.5,0,0),"upper_arm_L":(.9,0,-.8),"upper_arm_R":(-.3,0,.9),"thigh_L":(-.5,0,0),"shin_L":(.9,0,0)})
    action("new_record", [1, 18, 36, 54], lambda f:{"chest":(-.08,0,0),"upper_arm_L":(-2.2,0,-.25),"lower_arm_L":(-.4,0,0),"upper_arm_R":(-1.9,0,.25),"lower_arm_R":(-.6,0,0)})
    rig.animation_data.action = None
    bpy.context.scene.render.engine = "BLENDER_EEVEE"
    bpy.context.scene.world.color = (.005, .008, .015)
    bpy.ops.wm.save_as_mainfile(filepath=str(PLAYER_SOURCE))
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=str(PLAYER_GLB), export_format="GLB", export_animations=True, export_animation_mode="ACTIONS", export_apply=True)


def build_kit():
    reset()
    env_img = atlas(TEX / "neon_environment_trim.png", "environment")
    obs_img = atlas(TEX / "neon_obstacle_atlas.png", "obstacle")
    dark = material("Null_Graphite_Trim", (.012, .02, .035), image=env_img, metallic=.7, rough=.22)
    cyan = material("Null_Cyan", (0, .85, .82), 4.5, metallic=.35, rough=.16)
    danger = material("Null_Danger", (.95, .06, .25), 5.5, image=obs_img, metallic=.25, rough=.18)
    violet = material("Null_Violet", (.38, .08, .9), 4.0, metallic=.3, rough=.2)
    orange = material("Null_Orange", (1.0, .22, .03), 5.0, metallic=.25, rough=.18)
    kit = []
    def bars(name, specs):
        return join([bevel_cube(f"{name}_{i}", loc, scale, mat, bevel) for i,(loc,scale,mat,bevel) in enumerate(specs)], name)
    kit.append(bars("track_panel", [((0,0,0),(3.25,6,.12),dark,.06),((-3.1,0,.14),(.06,6,.05),cyan,.025),((3.1,0,.14),(.06,6,.05),cyan,.025),((0,0,.135),(.025,6,.02),cyan,.012)]))
    kit.append(bars("energy_wall", [((0,0,1.25),(1.22,.16,1.25),dark,.12),((0,-.18,1.25),(1.05,.04,1.02),danger,.05),((-1.2,0,1.25),(.08,.25,1.35),cyan,.04),((1.2,0,1.25),(.08,.25,1.35),cyan,.04)]))
    kit.append(bars("low_energy_beam", [((-1.15,0,.75),(.12,.2,.75),dark,.08),((1.15,0,.75),(.12,.2,.75),dark,.08),((0,0,1.0),(1.2,.16,.1),danger,.06)]))
    kit.append(bars("high_sweeping_beam", [((0,0,1.45),(1.45,.14,.09),danger,.06),((0,.02,1.45),(.9,.19,.03),cyan,.025)]))
    bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=.65, radius2=.35, depth=2.6, location=(0,0,1.3)); p=bpy.context.object; p.name="data_pylon"; p.data.materials.append(dark); kit.append(p)
    bpy.ops.mesh.primitive_torus_add(major_radius=1.15, minor_radius=.11, major_segments=16, minor_segments=6, location=(0,0,1.5), rotation=(math.pi/2,0,0)); ring=bpy.context.object; ring.data.materials.append(cyan)
    kit.append(join([ring,cylinder("gate_hub",(0,0,1.5),.24,.45,dark,10,rotation=(math.pi/2,0,0)),bevel_cube("gate_arm",(0,-.05,1.5),(1.35,.08,.1),danger,.05)],"rotating_gate"))
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=.55,location=(0,0,.35)); mine=bpy.context.object; mine.data.materials.append(danger)
    bpy.ops.mesh.primitive_torus_add(major_radius=.72,minor_radius=.055,major_segments=16,minor_segments=5,location=(0,0,.15)); mr=bpy.context.object; mr.data.materials.append(cyan); kit.append(join([mine,mr],"pulse_mine"))
    kit.append(bars("moving_lane_block", [((0,0,.8),(.72,.45,.8),dark,.16),((0,-.46,.85),(.55,.035,.5),violet,.035),((0,0,1.62),(.3,.3,.08),cyan,.05)]))
    kit.append(bars("collapsing_panel", [((0,0,.05),(1.0,2.0,.08),dark,.05),((0,0,.14),(.82,1.82,.025),danger,.015)]))
    kit.append(bars("compression_wall", [((-1.0,0,1.3),(.18,.65,1.3),dark,.12),((1.0,0,1.3),(.18,.65,1.3),dark,.12),((-0.78,-.15,1.3),(.035,.7,1.05),orange,.025),((.78,-.15,1.3),(.035,.7,1.05),orange,.025)]))
    kit.append(bars("alternating_barrier", [((-1.2,0,1.15),(.08,.18,1.15),cyan,.04),((1.2,0,1.15),(.08,.18,1.15),cyan,.04),((0,0,1.15),(1.18,.12,.08),violet,.05)]))
    kit.append(bars("cross_lane_laser", [((-3.0,0,.75),(.18,.28,.75),dark,.1),((3.0,0,.75),(.18,.28,.75),dark,.1),((0,0,.75),(3.0,.045,.045),danger,.025)]))
    debris=[]
    for i in range(9):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1,radius=.18+(i%3)*.07,location=((i%3-1)*.55,(i//3-1)*.2,.35+(i//3)*.55)); ob=bpy.context.object; ob.data.materials.append(violet if i%2 else danger); debris.append(ob)
    kit.append(join(debris,"digital_debris"))
    kit.append(bars("overhead_frame", [((-1.25,0,1.35),(.12,.2,1.35),dark,.08),((1.25,0,1.35),(.12,.2,1.35),dark,.08),((0,0,2.05),(1.3,.22,.18),danger,.08),((0,-.2,1.78),(1.15,.04,.08),cyan,.035)]))
    # Authored wedge ramp.
    verts=[(-1.2,-2,0),(1.2,-2,0),(-1.2,2,0),(1.2,2,0),(-1.2,2,1.25),(1.2,2,1.25)]
    faces=[(0,1,3,2),(2,3,5,4),(0,2,4),(1,5,3),(0,4,5,1)]
    me=bpy.data.meshes.new("launch_ramp_mesh"); me.from_pydata(verts,[],faces); me.materials.append(dark); ramp=bpy.data.objects.new("launch_ramp",me); bpy.context.collection.objects.link(ramp); kit.append(ramp)
    kit.append(bars("gravity_strip", [((0,0,.07),(1.1,2.0,.06),dark,.04),((0,-.7,.15),(.8,.22,.025),violet,.02),((0,0,.15),(.8,.22,.025),cyan,.02),((0,.7,.15),(.8,.22,.025),violet,.02)]))
    kit.append(bars("reactor_arch", [((-4,0,3),(.25,.3,3),dark,.15),((4,0,3),(.25,.3,3),dark,.15),((0,0,5.8),(4.2,.3,.25),dark,.15),((-3.7,-.28,3),(.04,.04,2.6),orange,.02),((3.7,-.28,3),(.04,.04,2.6),orange,.02)]))
    kit.append(bars("city_tower", [((0,0,4),(1.2,1.2,4),dark,.18),((0,-1.18,4),(.08,.04,3.4),cyan,.03),((.55,-1.18,4),(.035,.04,2.9),violet,.02)]))
    bpy.context.scene.world.color = (.002, .004, .01)
    bpy.ops.wm.save_as_mainfile(filepath=str(KIT_SOURCE))
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=str(KIT_GLB), export_format="GLB", export_animations=False, export_apply=True)


build_player()
build_kit()
print("NEON_ASSETS_CREATED", PLAYER_GLB, KIT_GLB)
