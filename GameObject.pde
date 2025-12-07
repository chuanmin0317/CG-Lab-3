public class GameObject {
    Transform transform;
    Mesh mesh;
    String name;
    Shader shader;

    GameObject() {
        transform = new Transform();
    }

    GameObject(String fname) {
        transform = new Transform();
        setMesh(fname);
        String[] sn = fname.split("\\\\");
        name = sn[sn.length - 1].substring(0, sn[sn.length - 1].length() - 4);
        shader = new Shader(new DepthVertexShader(), new DepthFragmentShader());
    }

    void reset() {
        transform.position.setZero();
        transform.rotation.setZero();
        transform.scale.setOnes();
    }

    void setMesh(String fname) {
        mesh = new Mesh(fname);
    }

    void Draw() {
        Matrix4 MVP = main_camera.Matrix().mult(localToWorld());

        for (int i=0; i<mesh.triangles.size(); i++) {
            Triangle triangle = mesh.triangles.get(i);

            Vector3[] position = triangle.verts;
            Vector4[] gl_Position = shader.vertex.main(new Object[]{position}, new Object[]{MVP});
            ArrayList<Vector4> clipped_verts = clipping(gl_Position);
            if (clipped_verts.size() < 3) continue;
            for (int k = 0; k < clipped_verts.size() - 2; k++) {
                
                Vector4[] tri_verts = { 
                    clipped_verts.get(0), 
                    clipped_verts.get(k+1), 
                    clipped_verts.get(k+2) 
                };

                Vector3[] s_Position = new Vector3[3];
                for (int j = 0; j < 3; j++) {
                    s_Position[j] = tri_verts[j].homogenized();
                }

                Vector3[] boundbox = findBoundBox(s_Position);
                float minX = map(min( max(boundbox[0].x, -1.0 ), 1.0), -1.0, 1.0, 0.0, renderer_size.z - renderer_size.x);
                float maxX = map(min( max(boundbox[1].x, -1.0 ), 1.0), -1.0, 1.0, 0.0, renderer_size.z - renderer_size.x);
                float minY = map(min( max(boundbox[0].y, -1.0 ), 1.0), -1.0, 1.0, 0.0, renderer_size.w - renderer_size.y);
                float maxY = map(min( max(boundbox[1].y, -1.0 ), 1.0), -1.0, 1.0, 0.0, renderer_size.w - renderer_size.y);

                for (int y = int(minY); y < maxY; y++) {
                    for (int x = int(minX); x < maxX; x++) {
                        float rx = map(x, 0.0 , renderer_size.z - renderer_size.x, -1, 1);
                        float ry = map(y, 0.0, renderer_size.w - renderer_size.y, -1, 1);
                        
                        if (!pnpoly(rx, ry, s_Position)) continue;

                        int index = y * int(renderer_size.z - renderer_size.x) + x;
                        float z = getDepth(rx, ry, s_Position );
                        
                        Vector4 c = shader.fragment.main(new Object[]{new Vector3(rx, ry, z)});

                        if (index >= 0 && index < GH_DEPTH.length && GH_DEPTH[index] > z) {
                             GH_DEPTH[index] = z;
                             renderBuffer.pixels[index] = color(c.x * 255, c.y*255, c.z*255);
                        }
                    }
                }
            }
        }        
        update();
    }

    void update() {
    }

    void debugDraw() {
        Matrix4 MVP = main_camera.Matrix().mult(localToWorld());
        Matrix4 Model = localToWorld();
        
        for (int i = 0; i < mesh.triangles.size(); i++) {
            Triangle triangle = mesh.triangles.get(i);

            Vector3 v0_world = Model.mult(triangle.verts[0].getVector4(1.0)).xyz();
            Vector3 v1_world = Model.mult(triangle.verts[1].getVector4(1.0)).xyz();
            Vector3 v2_world = Model.mult(triangle.verts[2].getVector4(1.0)).xyz();

            Vector3 edge1 = v1_world.sub(v0_world);
            Vector3 edge2 = v2_world.sub(v0_world);
            Vector3 normal = Vector3.cross(edge1, edge2).unit_vector();
            
            Vector3 camToVtx = v0_world.sub(cam_position);
            if (Vector3.dot(camToVtx, normal) >= 0) {
                continue;
            }

            Vector4[] gl_Position = new Vector4[3];
            for (int j = 0; j < 3; j++) {
                gl_Position[j] = MVP.mult(triangle.verts[j].getVector4(1.0));
            }

            ArrayList<Vector4> clipped_verts = clipping(gl_Position);
            
            if (clipped_verts.size() < 2) continue;

            for (int k = 0; k < clipped_verts.size(); k++) {
                Vector4 vCurrent = clipped_verts.get(k);
                Vector4 vNext = clipped_verts.get((k + 1) % clipped_verts.size());

                Vector3 ndcCurrent = vCurrent.homogenized();
                Vector3 ndcNext = vNext.homogenized();

                float x1 = map(ndcCurrent.x, -1, 1, renderer_size.x, renderer_size.z);
                float y1 = map(ndcCurrent.y, -1, 1, renderer_size.y, renderer_size.w);
                float x2 = map(ndcNext.x, -1, 1, renderer_size.x, renderer_size.z);
                float y2 = map(ndcNext.y, -1, 1, renderer_size.y, renderer_size.w);

                CGLine(x1, y1, x2, y2);
            }
        }
    }

    String getGameObjectName() {
        return name;
    }

    Matrix4 localToWorld() {
        // TODO HW3
        // You need to calculate the model Matrix here.
        Matrix4 translation = Matrix4.Trans(transform.position);

        Matrix4 rotationX = Matrix4.RotX(transform.rotation.x);
        Matrix4 rotationY = Matrix4.RotY(transform.rotation.y);
        Matrix4 rotationZ = Matrix4.RotZ(transform.rotation.z);

        Matrix4 rotation = rotationY.mult(rotationX).mult(rotationZ);
        Matrix4 scale = Matrix4.Scale(transform.scale);

        return translation.mult(rotation).mult(scale);

    }

    Matrix4 worldToLocal() {
        return Matrix4.Scale(transform.scale.inv()).mult(Matrix4.RotZ(-transform.rotation.z))
                .mult(Matrix4.RotX(-transform.rotation.x)).mult(Matrix4.RotY(-transform.rotation.y))
                .mult(Matrix4.Trans(transform.position.mult(-1)));
    }

    Vector3 forward() {
        return (Matrix4.RotZ(transform.rotation.z).mult(Matrix4.RotX(transform.rotation.y))
                .mult(Matrix4.RotY(transform.rotation.x)).zAxis()).mult(-1);
    }

    boolean isInside(Vector4 p, int plane) {
        switch(plane) {
            case 0: return p.w + p.x >= 0; // Left:   x >= -w
            case 1: return p.w - p.x >= 0; // Right:  x <= w
            case 2: return p.w + p.y >= 0; // Bottom: y >= -w
            case 3: return p.w - p.y >= 0; // Top:    y <= w
            case 4: return p.w + p.z >= 0; // Near:   z >= -w
            case 5: return p.w - p.z >= 0; // Far:    z <= w
        }
        return false;
    }

    Vector4 intersect(Vector4 p1, Vector4 p2, int plane) {
        float d1 = 0, d2 = 0;
        switch(plane) {
            case 0: d1 = p1.w + p1.x; d2 = p2.w + p2.x; break;
            case 1: d1 = p1.w - p1.x; d2 = p2.w - p2.x; break;
            case 2: d1 = p1.w + p1.y; d2 = p2.w + p2.y; break;
            case 3: d1 = p1.w - p1.y; d2 = p2.w - p2.y; break;
            case 4: d1 = p1.w + p1.z; d2 = p2.w + p2.z; break;
            case 5: d1 = p1.w - p1.z; d2 = p2.w - p2.z; break;
        }
        
        float t = d1 / (d1 - d2);
        
        Vector4 result = new Vector4(
            p1.x + (p2.x - p1.x) * t,
            p1.y + (p2.y - p1.y) * t,
            p1.z + (p2.z - p1.z) * t,
            p1.w + (p2.w - p1.w) * t
        );
        
        return result;
    }

    ArrayList<Vector4> clipping(Vector4[] verts) {
        
        ArrayList<Vector4> output = new ArrayList<Vector4>();
        for(Vector4 v : verts) output.add(v);
    
        for (int plane = 0; plane < 6; plane++) {
            if (output.isEmpty()) return output; 
            
            ArrayList<Vector4> input = new ArrayList<Vector4>(output);
            output.clear();
            
            for (int i = 0; i < input.size(); i++) {
                Vector4 curr = input.get(i);
                Vector4 prev = input.get((i + input.size() - 1) % input.size()); 
                
                boolean inCurr = isInside(curr, plane);
                boolean inPrev = isInside(prev, plane);
                
                if (inCurr) {
                    if (!inPrev) {
                        output.add(intersect(prev, curr, plane));
                    }
                    output.add(curr);
                } else if (inPrev) {
                    output.add(intersect(prev, curr, plane));
                }
            }
        }

        return output;
    }
}
