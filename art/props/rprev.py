from kit import *
import sys
def ex(bpy):
    import math
    from mathutils import Matrix,Vector
    # pose upper and hair as the game does, add a stand-in head and desk
    wa=Vector((0,0,-.552)); R=Matrix.Translation(wa)@Matrix.Rotation(math.radians(-14)*-1*-1,4,'X')@Matrix.Translation(-wa)
    for o in bpy.data.objects:
        if o.name in('Upper','Hair'): o.matrix_world=R@o.matrix_world
    def m(col):
        x=bpy.data.materials.new('h');x.use_nodes=True;x.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(*[c**2.2 for c in col],1);x.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.7;return x
    sk=m(hexc('b0927c'))
    for c,s in (((0,0,1.51),(.6,.6,.6)),((0,.36,1.476),(.515,.2375,.515)),((.64,-.02,1.456),(.055,.095,.138)),((-.64,-.02,1.456),(.055,.095,.138)),((.23,.59,1.54),(.11,.06,.09)),((-.23,.59,1.54),(.11,.06,.09)),((0,.62,1.41),(.065,.095,.115))):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=1,location=c); o=bpy.context.object;o.scale=s;bpy.ops.object.shade_smooth();o.data.materials.append(sk if abs(c[2]-1.54)>.001 else m((.85,.83,.78)));bpy.context.view_layer.update();o.matrix_world=R@o.matrix_world
    bpy.ops.mesh.primitive_cube_add(size=1,location=(0,3.2,-1.4));o=bpy.context.object;o.scale=(9,2.7,3.66);o.data.materials.append(m((.2,.11,.07)))
render('/mnt/user-data/outputs/Receptionist.glb',[((0,1.6,-6.8),(0,.75,-.4)),((-2.8,2.6,5.4),(0,.5,-.2)),((5.8,1.7,.8),(0,.5,-.5)),((-3.6,2.2,-4.2),(0,.7,-.8))],'/tmp/rec.png',extra=ex)
