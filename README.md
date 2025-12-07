### 1. Completed Tasks
- [x] Correctly implement the 3 matrices.
- [x] Correctly implement depth buffer.
- [x] Correctly implement camera control.
- [x] Correctly implement backculling.
- [x] (Bonus) Successfully implement 3D Clipping

### 2. Screenshots
**一般功能展示**

https://github.com/user-attachments/assets/9f368717-da6c-44f2-ba20-5ee07377ebc8

**Depth Buffer展示**

https://github.com/user-attachments/assets/dcd31e96-f69d-4c45-a54a-29e73a19c022


### 3. How Tasks Were Completed

#### Rotation Matrix
  ```Java
  // Matrix4.pde
  void makeRotX(float a) {
    // TODO HW2
    // You need to implement the rotation of x-axis matrix here.
     makeIdentity();
     m[5] = cos(a);
    m[6] = -sin(a);
    m[9] = sin(a);
    m[10]= cos(a);
  }
  void makeRotY(float a) {
    // TODO HW2
    // You need to implement the rotation of y-axis matrix here.
    makeIdentity();
    m[0] = cos(a);
    m[2] = sin(a);
    m[8] = -sin(a);
    m[10]= cos(a);
  }
  void makeRotZ(float a) {
    // TODO HW2
    // You need to implement the rotation of z-axis matrix here.
    makeIdentity();
    m[0] = cos(a);
    m[1] = -sin(a);
    m[4] = sin(a);
    m[5] = cos(a);
  }
  ```
#### Model Transformation
將物件的縮放 (Scale)、旋轉 (Rotation)、平移 (Translation) 組合為一個 Model Matrix。乘法順序為 $T \times R \times S$。
```Java
// GameObject.pde
Matrix4 localToWorld() {
    Matrix4 translation = Matrix4.Trans(transform.position);
    Matrix4 rotationX = Matrix4.RotX(transform.rotation.x);
    Matrix4 rotationY = Matrix4.RotY(transform.rotation.y);
    Matrix4 rotationZ = Matrix4.RotZ(transform.rotation.z);
    Matrix4 rotation = rotationY.mult(rotationX).mult(rotationZ);
    Matrix4 scale = Matrix4.Scale(transform.scale);

    return translation.mult(rotation).mult(scale);
}
```
#### Camera & Projection
View Matrix (setPositionOrientation):使用 LookAt 演算法計算 View Matrix。計算 Forward ($z$), Right ($x$), Up ($y$) 向量並構建矩陣。
```Java
// Camera.pde
void setPositionOrientation(Vector3 pos, Vector3 lookat) {
    Vector3 zAxis = Vector3.sub(pos, lookat).unit_vector();
    
    Vector3 up = new Vector3(0, 1, 0);
    Vector3 xAxis = Vector3.cross(up, zAxis).unit_vector();
    
    Vector3 yAxis = Vector3.cross(zAxis, xAxis);

    worldView = Matrix4.Identity();
    
    worldView.m[0] = xAxis.x; 
    worldView.m[1] = xAxis.y; 
    worldView.m[2] = xAxis.z;
    worldView.m[3] = -Vector3.dot(xAxis, pos);
    
    worldView.m[4] = yAxis.x;
    worldView.m[5] = yAxis.y;
    worldView.m[6] = yAxis.z;
    worldView.m[7] = -Vector3.dot(yAxis, pos);
    
    worldView.m[8] = zAxis.x;
    worldView.m[9] = zAxis.y;
    worldView.m[10] = zAxis.z;
    worldView.m[11] = -Vector3.dot(zAxis, pos);
    
    worldView.m[12] = 0.0f;
    worldView.m[13] = 0.0f;
    worldView.m[14] = 0.0f;
    worldView.m[15] = 1.0f;
}
```
Projection Matrix (setSize): 根據 FOV、長寬比 (Aspect Ratio)、Near/Far 平面計算透視投影矩陣。
```Java
void setSize(int w, int h, float n, float f) {
    wid = w;
    hei = h;
    near = n;
    far = f;

    float aspect = (float)wid / hei;
    
    float fovRad = radians(GH_FOV); 
    float tanHalfFov = tan(fovRad / 2.0f);
    
    projection = new Matrix4();
    projection.makeZero(); 
    
    projection.m[0]  = 1.0f / (aspect * tanHalfFov);
    projection.m[5]  = 1.0f / tanHalfFov;
    projection.m[10] = -(far + near) / (far - near);
    projection.m[11] = -(2.0f * far * near) / (far - near);
    
    projection.m[14] = -1.0f;

}
```
#### Depth Buffer & Control
Depth Buffer:在光柵化過程中，計算每個像素的深度值 $Z$。僅當新像素的 $Z$ 值小於緩衝區中的值時（更靠近攝影機），才更新顏色與深度。
```Java
// util.pde
public float getDepth(float x, float y, Vector3[] vertex) {
    // TODO HW3
    // You need to calculate the depth (z) in the triangle (vertex) based on the
    // positions x and y. and return the z value;

    Vector3 v0 = vertex[0];
    Vector3 v1 = vertex[1];
    Vector3 v2 = vertex[2];

    Vector3 v01 = v1.sub(v0);
    Vector3 v02 = v2.sub(v0);

    Vector3 n = Vector3.cross(v01, v02);


    if (n.z == 0) return v0.z; 

    float z = v0.z - (n.x * (x - v0.x) + n.y * (y - v0.y)) / n.z;

    return z;
}
```
Camera Control: 實作 WASD 移動 X/Z 軸，QE 移動 Y 軸。
```Java
// HW3.pde
void cameraControl(){
    // You can write your own camera control function here.
    // Use setPositionOrientation(Vector3 position,Vector3 lookat) to modify the ViewMatrix.
    // Hint : Use keyboard event and mouse click event to change the position of the camera.       
    float speed = 0.2f;

    if (keyPressed) {

        if (key == 'w' || key == 'W') {
            cam_position.z += speed;
        }
        if (key == 's' || key == 'S') {
            cam_position.z -= speed;
        }

        if (key == 'a' || key == 'A') {
            cam_position.x -= speed;
        }
        if (key == 'd' || key == 'D') {
            cam_position.x += speed;
        }

        if (key == 'q' || key == 'Q') {
            cam_position.y -= speed;
        }
        if (key == 'e' || key == 'E') {
            cam_position.y += speed;
        }
    }

    main_camera.setPositionOrientation(cam_position, new Vector3(0,0,1));

}
```
#### Advanced Rendering
Backculling:計算視線向量與三角形法向量的點積。若結果同向或垂直，代表該面背對攝影機，予以剔除。
```Java
// GameObject.pde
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
```
3D Clipping: 針對齊次座標空間的 6 個平面 (Near, Far, Left, Right, Top, Bottom) 進行裁剪。確保線框模式與填色模式都不會超出視窗邊界。
```Java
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
```
### 4. LLM usage
1.  請求協助完成 HW3 所需的演算法。
2.  請求協助實作clipping功能，並整合進原有的程式碼當中。
3.  debug
